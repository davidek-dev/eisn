import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';

/// Plan settings pinned for presentation tests, so they do not change when
/// the app's own settings source does. Runs on Tuesday, Wednesday,
/// Thursday, Saturday and Sunday from Tuesday 15.12.2026; Monday and
/// Friday are rest days with the morning routine.
final testPlanSettings = PlanSettings(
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
