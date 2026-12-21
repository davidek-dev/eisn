import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/plan_date.dart';
import '../domain/training_log.dart';
import '../domain/training_session.dart';

part 'training_log_repository.g.dart';

/// Reads and writes what the user logged after a session. Stays on the
/// device (ADR 0001).
class TrainingLogRepository {
  TrainingLogRepository(this._db);

  final AppDatabase _db;

  /// The logs of the given sessions, by session id. Sessions without a log
  /// are missing from the result.
  Future<Map<int, TrainingLog>> logsFor(Iterable<int> sessionIds) async {
    final ids = sessionIds.toList(growable: false);
    if (ids.isEmpty) return const {};
    final t = _db.trainingLogs;
    final rows = await (_db.select(
      t,
    )..where((l) => l.sessionId.isIn(ids))).get();
    return Map.unmodifiable({
      for (final row in rows) row.sessionId: _toDomain(row),
    });
  }

  /// The days of runs logged as skipped, for the plan to adapt after
  /// them (EIS-66). A run that was ticked done afterwards is not skipped:
  /// the done tick wins over an older skip, as in the today view.
  Future<Set<PlanDate>> skippedRunDates() async {
    final s = _db.trainingSessions;
    final l = _db.trainingLogs;
    final query =
        _db.select(s).join([innerJoin(l, l.sessionId.equalsExp(s.id))])..where(
          s.kind.equals(SessionKind.run.name) &
              s.completedAt.isNull() &
              l.outcome.equals(LogOutcome.skipped.name),
        );
    final rows = await query.get();
    return Set.unmodifiable({
      for (final row in rows) PlanDate.fromLocal(row.readTable(s).scheduledAt),
    });
  }

  /// Stores [log] for [sessionId], replacing an earlier log of that session.
  /// Fields that are null in [log] are cleared.
  Future<void> save(int sessionId, TrainingLog log) {
    return _db
        .into(_db.trainingLogs)
        .insertOnConflictUpdate(
          TrainingLogsCompanion.insert(
            sessionId: Value(sessionId),
            outcome: log.outcome.name,
            feel: Value(log.feel),
            sleepHours: Value(log.sleepHours),
            pain: Value(log.pain?.name),
            note: Value(log.note),
            distanceMeters: Value(log.distanceMeters),
            durationMinutes: Value(log.durationMinutes),
          ),
        );
  }

  static TrainingLog _toDomain(TrainingLogRow row) => TrainingLog(
    outcome: LogOutcome.parse(row.outcome),
    feel: row.feel,
    sleepHours: row.sleepHours,
    pain: row.pain == null ? null : PainLevel.parse(row.pain!),
    note: row.note,
    distanceMeters: row.distanceMeters,
    durationMinutes: row.durationMinutes,
  );
}

@riverpod
TrainingLogRepository trainingLogRepository(Ref ref) =>
    TrainingLogRepository(ref.watch(appDatabaseProvider));

/// The skipped run days the plan adapts after. Invalidate it after a log
/// is saved.
@riverpod
Future<Set<PlanDate>> skippedRunDates(Ref ref) =>
    ref.watch(trainingLogRepositoryProvider).skippedRunDates();
