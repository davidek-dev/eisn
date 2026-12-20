import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/plan_date.dart';
import '../domain/plan_setup.dart';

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

  /// The stored plan, or null when none was created yet or the stored
  /// values cannot be read. A plan that cannot be read is treated as no
  /// plan, so the app falls back to its interim plan instead of failing.
  Future<PlanSetup?> load() async {
    final rows = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.isIn([runDaysKey, runWalkStartKey]))).get();
    final values = {for (final row in rows) row.key: row.value};
    final days = values[runDaysKey];
    final start = values[runWalkStartKey];
    if (days == null || start == null) return null;
    try {
      return PlanSetup(
        runDays: {for (final day in days.split(',')) int.parse(day)},
        runWalkStart: PlanDate.parse(start),
      );
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  /// Stores [setup], replacing the earlier plan. Both values are written
  /// together, so a failure never leaves new days with an old start.
  Future<void> save(PlanSetup setup) => _db.transaction(() async {
    final days = (setup.runDays.toList()..sort()).join(',');
    for (final (key, value) in [
      (runDaysKey, days),
      (runWalkStartKey, setup.runWalkStart.toString()),
    ]) {
      await _db
          .into(_db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: key, value: value),
          );
    }
  });
}

@riverpod
PlanSetupRepository planSetupRepository(Ref ref) =>
    PlanSetupRepository(ref.watch(appDatabaseProvider));
