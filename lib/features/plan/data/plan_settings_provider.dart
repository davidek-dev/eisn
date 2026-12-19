import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/plan_date.dart';
import '../domain/plan_settings.dart';

part 'plan_settings_provider.g.dart';

/// The settings the plan engine runs on.
///
/// INTERIM VALUE. Until plan creation exists (EIS-51) this is a fixed
/// plan: week 1 on Monday 30.11.2026 (`W1_MON` in `gen.py`), the run/walk
/// progression starting on Tuesday 15.12.2026, runs on Tuesday, Wednesday,
/// Thursday, Saturday and Sunday (owner decision 2026-12-19), and a 28:00
/// 5 km time as a placeholder.
///
/// EIS-51 replaces the source behind this provider (stored settings or the
/// plan creation result) and keeps its type, so the today view needs no
/// change. Consumers only `ref.watch(planSettingsProvider)`.
@riverpod
PlanSettings planSettings(Ref ref) => PlanSettings(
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
