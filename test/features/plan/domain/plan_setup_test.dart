import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = PlanDate(2026, 12, 21);

  group('PlanSetup', () {
    test('holds the run days and the start', () {
      final setup = PlanSetup(
        runDays: {DateTime.tuesday, DateTime.thursday},
        runWalkStart: start,
      );

      expect(setup.runDays, {DateTime.tuesday, DateTime.thursday});
      expect(setup.runWalkStart, start);
    });

    test('rejects no run day', () {
      expect(
        () => PlanSetup(runDays: {}, runWalkStart: start),
        throwsArgumentError,
      );
    });

    test('rejects a weekday outside 1 to 7', () {
      expect(
        () => PlanSetup(runDays: {0, 2}, runWalkStart: start),
        throwsArgumentError,
      );
      expect(
        () => PlanSetup(runDays: {2, 8}, runWalkStart: start),
        throwsArgumentError,
      );
    });

    test('keeps its own copy of the days', () {
      final days = {DateTime.monday};
      final setup = PlanSetup(runDays: days, runWalkStart: start);
      days.add(DateTime.friday);

      expect(setup.runDays, {DateTime.monday});
      expect(() => setup.runDays.add(DateTime.friday), throwsUnsupportedError);
    });

    test('is equal by days and start, whatever the order of the days', () {
      final a = PlanSetup(runDays: {2, 4, 6}, runWalkStart: start);
      final b = PlanSetup(runDays: {6, 2, 4}, runWalkStart: start);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(PlanSetup(runDays: {2, 4}, runWalkStart: start)));
      expect(
        a,
        isNot(
          PlanSetup(runDays: {2, 4, 6}, runWalkStart: PlanDate(2026, 12, 22)),
        ),
      );
    });
  });

  group('PlanSettings.withSetup', () {
    final base = PlanSettings(
      week1Monday: PlanDate(2026, 11, 30),
      runWalkStart: PlanDate(2026, 12, 15),
      runDays: const {DateTime.monday},
      fiveKmTime: const Duration(minutes: 28),
    );

    test('takes the run days and the start, keeps the rest', () {
      final settings = base.withSetup(
        PlanSetup(runDays: {2, 4, 7}, runWalkStart: start),
      );

      expect(settings.runDays, {2, 4, 7});
      expect(settings.runWalkStart, start);
      expect(settings.week1Monday, base.week1Monday);
      expect(settings.fiveKmTime, base.fiveKmTime);
    });

    test('the plan engine runs on exactly the chosen days', () {
      final settings = base.withSetup(
        PlanSetup(
          runDays: {DateTime.tuesday, DateTime.saturday},
          runWalkStart: start,
        ),
      );

      final days = generateRunWalkPlan(
        start: settings.runWalkStart,
        end: settings.runWalkStart.addDays(13),
        runDays: settings.runDays,
      );

      expect(
        days.where((d) => !d.isRestDay).map((d) => d.date.weekday),
        everyElement(anyOf(DateTime.tuesday, DateTime.saturday)),
      );
      expect(days.where((d) => !d.isRestDay), hasLength(4));
      // Main and easy runs alternate over the chosen days.
      expect(days.where((d) => !d.isRestDay).map((d) => d.session!.kind), [
        RunWalkKind.main,
        RunWalkKind.easy,
        RunWalkKind.main,
        RunWalkKind.easy,
      ]);
    });
  });
}
