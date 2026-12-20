import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/training_session.dart';

part 'training_session_repository.g.dart';

/// Reads and writes training sessions in the local database.
class TrainingSessionRepository {
  TrainingSessionRepository(this._db);

  final AppDatabase _db;

  /// Sessions scheduled on the calendar day of [day], earliest first.
  Future<List<TrainingSession>> sessionsOn(DateTime day) => sessionsBetween(
    DateTime(day.year, day.month, day.day),
    DateTime(day.year, day.month, day.day + 1),
  );

  /// Sessions scheduled from [start] (inclusive) to [end] (exclusive),
  /// earliest first.
  Future<List<TrainingSession>> sessionsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final t = _db.trainingSessions;
    final rows =
        await (_db.select(t)
              ..where(
                (s) =>
                    s.scheduledAt.isBiggerOrEqualValue(start) &
                    s.scheduledAt.isSmallerThanValue(end),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.scheduledAt)]))
            .get();
    return List.unmodifiable(rows.map(_toDomain));
  }

  /// Stores a new session and returns its id.
  Future<int> add({
    required DateTime scheduledAt,
    required SessionKind kind,
    required String title,
    int? plannedMinutes,
    DateTime? completedAt,
  }) {
    return _db
        .into(_db.trainingSessions)
        .insert(
          TrainingSessionsCompanion.insert(
            scheduledAt: scheduledAt,
            kind: kind.name,
            title: title,
            plannedMinutes: Value(plannedMinutes),
            completedAt: Value(completedAt),
          ),
        );
  }

  /// Marks the session [id] as done at [at].
  Future<void> markCompleted(int id, DateTime at) => _setCompletedAt(id, at);

  /// Marks the session [id] as open again, for example after a mistaken tap.
  Future<void> markOpen(int id) => _setCompletedAt(id, null);

  Future<void> _setCompletedAt(int id, DateTime? at) async {
    final t = _db.trainingSessions;
    await (_db.update(t)..where((s) => s.id.equals(id))).write(
      TrainingSessionsCompanion(completedAt: Value(at)),
    );
  }

  static TrainingSession _toDomain(TrainingSessionRow row) => TrainingSession(
    id: row.id,
    scheduledAt: row.scheduledAt,
    kind: SessionKind.parse(row.kind),
    title: row.title,
    plannedMinutes: row.plannedMinutes,
    completedAt: row.completedAt,
  );
}

@riverpod
TrainingSessionRepository trainingSessionRepository(Ref ref) =>
    TrainingSessionRepository(ref.watch(appDatabaseProvider));
