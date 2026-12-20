import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/plan_date.dart';
import '../domain/plan_settings.dart';
import 'plan_setup_store.dart';

part 'plan_settings_provider.g.dart';

/// The plan before the owner creates one: week 1 on Monday 30.11.2026
/// (`W1_MON` in `gen.py`), the run/walk progression starting on Tuesday
/// 15.12.2026, runs on Tuesday, Wednesday, Thursday, Saturday and Sunday
/// (owner decision 2026-12-19), and a 28:00 5 km time as a placeholder.
///
/// INTERIM. The week 1 anchor and the 5 km time stay interim until the plan
/// restart (EIS-64) and the goal paces (EIS-36) set them.
final interimPlanSettings = PlanSettings(
  week1Monday: PlanDate(2026, 11, 30),
  runWalkStart: PlanDate(2026, 12, 15),
  runDays: const {
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.saturday,
    DateTime.sunday,
  },
  fiveKmTime: const Duration(minutes: 28),
);

/// The settings the plan engine runs on.
///
/// The run days and the start of the progression are the plan the owner
/// created in the plan setup (EIS-51); until there is one, the
/// [interimPlanSettings]. Synchronous on purpose: the startup loads the
/// stored plan before the first screen (`planSetupStoreProvider`), and
/// consumers only `ref.watch(planSettingsProvider)`.
@riverpod
PlanSettings planSettings(Ref ref) {
  final setup = ref.watch(planSetupStoreProvider).value;
  return setup == null
      ? interimPlanSettings
      : interimPlanSettings.withSetup(setup);
}
