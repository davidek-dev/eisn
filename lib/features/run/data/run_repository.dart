import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/position_fix.dart';
import '../domain/run_draft.dart';
import '../domain/run_interval_plan.dart';
import '../domain/run_session.dart';

part 'run_repository.g.dart';

/// Summary of a finished run. [hasRoute] is false after the user deleted
/// the route.
class RunSummary {
  const RunSummary({
    required this.id,
    required this.startedAt,
    required this.finishedAt,
    required this.movingTime,
    required this.distanceMeters,
    required this.hasRoute,
    this.trainingSessionId,
    this.plan,
  });

  final int id;
  final int? trainingSessionId;
  final DateTime startedAt;
  final DateTime finishedAt;
  final Duration movingTime;
  final double distanceMeters;
  final bool hasRoute;

  /// The plan the run followed. Null or empty for a free run.
  final IntervalPlan? plan;

  IntervalPlan get intervals => plan ?? IntervalPlan.none;

  /// Average pace in seconds per kilometre, null below 10 m.
  double? get paceSecPerKm =>
      distanceMeters < 10 ? null : movingTime.inSeconds / distanceMeters * 1000;
}

/// Finished runs and their GPS routes, in the `run_records` and
/// `run_route_points` tables. Health data: local only, nothing is deleted
/// unless the user deletes it (EIS-85).
class RunRepository {
  RunRepository(this._db);

  final AppDatabase _db;

  /// Stores a finished [session] with its full route and returns the run
  /// id. [trainingSessionId] links the run to the planned session.
  ///
  /// Throws a [StateError] when the session is not finished.
  Future<int> saveFinished(RunSession session, {int? trainingSessionId}) {
    final startedAt = session.startedAt;
    final finishedAt = session.finishedAt;
    if (session.state != RunSessionState.finished ||
        startedAt == null ||
        finishedAt == null) {
      throw StateError('Only a finished run can be saved.');
    }
    return _db.transaction(() async {
      final id = await _db
          .into(_db.runRecords)
          .insert(
            RunRecordsCompanion.insert(
              trainingSessionId: Value(trainingSessionId),
              startedAt: startedAt,
              finishedAt: finishedAt,
              movingSeconds: session.movingTimeAt(finishedAt).inSeconds,
              distanceMeters: session.distanceMeters,
              intervals: Value(encodeIntervals(session.plan)),
            ),
          );
      await _insertRoute(id, session.route);
      // The run is safe now, the parts written on the way are not needed.
      await _db.delete(_db.runDraftParts).go();
      return id;
    });
  }

  Future<void> _insertRoute(int id, List<PositionFix> route) =>
      _db.batch((batch) {
        batch.insertAll(_db.runRoutePoints, [
          for (var i = 0; i < route.length; i++)
            RunRoutePointsCompanion.insert(
              runId: id,
              seq: i,
              latitude: route[i].latitude,
              longitude: route[i].longitude,
              timeMs: route[i].time.millisecondsSinceEpoch,
              accuracyMeters: Value(route[i].accuracyMeters),
              altitudeMeters: Value(route[i].altitudeMeters),
            ),
        ]);
      });

  /// Forgets the parts of an earlier recording, before a new run starts.
  Future<void> clearDraft() => _db.delete(_db.runDraftParts).go();

  /// Stores one part of the running recording, see [RunDraft].
  Future<void> saveDraftPart(int seq, String payload) => _db
      .into(_db.runDraftParts)
      .insertOnConflictUpdate(
        RunDraftPartsCompanion.insert(seq: Value(seq), payload: payload),
      );

  /// Turns a recording that never got finished into a stored run: the app
  /// was closed in the middle, or storing it failed. Returns the run id, or
  /// null when there is nothing to recover. Call it only while no run is
  /// going.
  Future<int?> recoverDraft() => _db.transaction(() async {
    final rows = await (_db.select(
      _db.runDraftParts,
    )..orderBy([(p) => OrderingTerm.asc(p.seq)])).get();
    if (rows.isEmpty) return null;
    final draft = RunDraft.join([for (final row in rows) row.payload]);
    int? id;
    // Started by accident: no distance and less than a minute.
    if (draft != null &&
        (draft.distanceMeters >= 10 || draft.moving.inSeconds >= 60)) {
      id = await _db
          .into(_db.runRecords)
          .insert(
            RunRecordsCompanion.insert(
              startedAt: draft.startedAt,
              finishedAt: draft.at,
              movingSeconds: draft.moving.inSeconds,
              distanceMeters: draft.distanceMeters,
              intervals: Value(draft.intervals),
            ),
          );
      await _insertRoute(id, draft.route);
    }
    await _db.delete(_db.runDraftParts).go();
    return id;
  });

  /// All finished runs, newest first.
  Future<List<RunSummary>> runs() async {
    final rows =
        await (_db.select(_db.runRecords)..orderBy([
              (r) => OrderingTerm.desc(r.startedAt),
              (r) => OrderingTerm.desc(r.id),
            ]))
            .get();
    return List.unmodifiable([for (final r in rows) _summary(r)]);
  }

  Future<RunSummary?> run(int id) async {
    final row = await (_db.select(
      _db.runRecords,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : _summary(row);
  }

  /// The route of run [id] in recording order. Empty when the run has no
  /// route any more.
  Future<List<PositionFix>> route(int id) async {
    final rows =
        await (_db.select(_db.runRoutePoints)
              ..where((p) => p.runId.equals(id))
              ..orderBy([(p) => OrderingTerm.asc(p.seq)]))
            .get();
    return List.unmodifiable([
      for (final p in rows)
        PositionFix(
          latitude: p.latitude,
          longitude: p.longitude,
          time: DateTime.fromMillisecondsSinceEpoch(p.timeMs, isUtc: true),
          accuracyMeters: p.accuracyMeters,
          altitudeMeters: p.altitudeMeters,
        ),
    ]);
  }

  /// Deletes the route of run [id]. The summary stays. Does nothing when
  /// the run has no route.
  Future<void> deleteRoute(int id, {required DateTime now}) =>
      _db.transaction(() async {
        await (_db.delete(
          _db.runRoutePoints,
        )..where((p) => p.runId.equals(id))).go();
        await (_db.update(_db.runRecords)
              ..where((r) => r.id.equals(id) & r.routeDeletedAt.isNull()))
            .write(RunRecordsCompanion(routeDeletedAt: Value(now)));
      });

  RunSummary _summary(RunRecordRow r) => RunSummary(
    id: r.id,
    trainingSessionId: r.trainingSessionId,
    startedAt: r.startedAt,
    finishedAt: r.finishedAt,
    movingTime: Duration(seconds: r.movingSeconds),
    distanceMeters: r.distanceMeters,
    hasRoute: r.routeDeletedAt == null,
    plan: decodeIntervals(r.intervals),
  );
}

@riverpod
RunRepository runRepository(Ref ref) =>
    RunRepository(ref.watch(appDatabaseProvider));
