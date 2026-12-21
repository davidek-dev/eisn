import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/plan_date.dart';
import '../domain/plan_setup.dart';
import '../domain/running_goal.dart';

part 'plan_setup_repository.g.dart';

/// Reads and writes the plan the owner created, in the `app_settings`
/// table of the app database (ADR 0001).
class PlanSetupRepository {
  PlanSetupRepository(this._db);

  final AppDatabase _db;

  /// Key of the run days. The value is the weekday numbers 1 (Monday) to
  /// 7 (Sunday), ascending and separated by commas, for example `2,3,4,6,7`.
  static const String runDaysKey = 'plan.runDays';

  /// Key of the first day of the progression. The value is `yyyy-mm-dd`.
  static const String runWalkStartKey = 'plan.runWalkStart';

  /// Key of the distance the plan trains for. The value is the name of a
  /// [RaceDistance]. Optional: plans stored before it existed have none.
  static const String distanceKey = 'plan.distance';

  /// Key of the last day of the plan, `yyyy-mm-dd`. Optional like
  /// [distanceKey].
  static const String endDateKey = 'plan.endDate';

  /// The stored plan, or null when none was created yet or the stored
  /// values cannot be read. A plan that cannot be read is treated as no
  /// plan, so the app falls back to its interim plan instead of failing.
  Future<PlanSetup?> load() async {
    final rows =
        await (_db.select(_db.appSettings)..where(
              (s) => s.key.isIn([
                runDaysKey,
                runWalkStartKey,
                distanceKey,
                endDateKey,
              ]),
            ))
            .get();
    final values = {for (final row in rows) row.key: row.value};
    final days = values[runDaysKey];
    final start = values[runWalkStartKey];
    if (days == null || start == null) return null;
    try {
      return PlanSetup(
        runDays: {for (final day in days.split(',')) int.parse(day)},
        runWalkStart: PlanDate.parse(start),
        distance:
            RaceDistance.values.asNameMap()[values[distanceKey]] ??
            RaceDistance.fiveKm,
        endDate: switch (values[endDateKey]) {
          final end? => PlanDate.parse(end),
          null => null,
        },
      );
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  /// Stores [setup], replacing the earlier plan. All values are written
  /// together, so a failure never leaves new days with an old start. A plan
  /// without a last day removes the stored one.
  Future<void> save(PlanSetup setup) => _db.transaction(() async {
    final days = (setup.runDays.toList()..sort()).join(',');
    for (final (key, value) in [
      (runDaysKey, days),
      (runWalkStartKey, setup.runWalkStart.toString()),
      (distanceKey, setup.distance.name),
    ]) {
      await _db
          .into(_db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: key, value: value),
          );
    }
    final end = setup.endDate;
    if (end == null) {
      await (_db.delete(
        _db.appSettings,
      )..where((s) => s.key.equals(endDateKey))).go();
    } else {
      await _db
          .into(_db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: endDateKey, value: end.toString()),
          );
    }
  });
}

@riverpod
PlanSetupRepository planSetupRepository(Ref ref) =>
    PlanSetupRepository(ref.watch(appDatabaseProvider));
