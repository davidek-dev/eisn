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
  Future<List<TrainingSession>> sessionsOn(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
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
    return rows.map(_toDomain).toList(growable: false);
  }

  /// Stores a new session and returns its id.
  Future<int> add({
    required DateTime scheduledAt,
    required SessionKind kind,
    required String title,
    int? plannedMinutes,
  }) {
    return _db
        .into(_db.trainingSessions)
        .insert(
          TrainingSessionsCompanion.insert(
            scheduledAt: scheduledAt,
            kind: kind.name,
            title: title,
            plannedMinutes: Value(plannedMinutes),
          ),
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
