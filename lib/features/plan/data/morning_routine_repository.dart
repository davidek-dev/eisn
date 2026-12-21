import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/exercise_dose.dart';

part 'morning_routine_repository.g.dart';

/// Reads and writes the ticks of the morning routine checklist.
class MorningRoutineRepository {
  MorningRoutineRepository(this._db);

  final AppDatabase _db;

  /// The exercises ticked on the calendar day of [day].
  Future<Set<Exercise>> checkedOn(DateTime day) async {
    final t = _db.morningRoutineChecks;
    final rows = await (_db.select(
      t,
    )..where((c) => c.day.equals(_midnight(day)))).get();
    return {
      for (final row in rows)
        // Names of exercises removed from the plan are skipped, not fatal.
        ?_exerciseByName[row.exercise],
    };
  }

  /// Ticks or unticks [exercise] on the calendar day of [day].
  Future<void> setChecked(
    DateTime day,
    Exercise exercise, {
    required bool checked,
  }) async {
    final t = _db.morningRoutineChecks;
    if (checked) {
      await _db
          .into(t)
          .insertOnConflictUpdate(
            MorningRoutineChecksCompanion.insert(
              day: _midnight(day),
              exercise: exercise.name,
            ),
          );
    } else {
      await (_db.delete(t)..where(
            (c) =>
                c.day.equals(_midnight(day)) & c.exercise.equals(exercise.name),
          ))
          .go();
    }
  }

  static DateTime _midnight(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  static final Map<String, Exercise> _exerciseByName = {
    for (final e in Exercise.values) e.name: e,
  };
}

@riverpod
MorningRoutineRepository morningRoutineRepository(Ref ref) =>
    MorningRoutineRepository(ref.watch(appDatabaseProvider));
