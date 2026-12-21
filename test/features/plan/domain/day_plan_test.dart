import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Week 1 starts Monday 30.11.2026, as in gen.py. The run/walk plan starts
  // on Tuesday 15.12. and runs Tuesday to Thursday plus the weekend.
  final settings = PlanSettings(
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

  DayPlan planFor(int y, int m, int d) =>
      dayPlanFor(PlanDate(y, m, d), settings);

  group('PlanSettings', () {
    test('rejects a week 1 that is not a Monday', () {
      expect(
        () => PlanSettings(
          week1Monday: PlanDate(2026, 12, 1),
          runWalkStart: PlanDate(2026, 12, 1),
          runDays: const {DateTime.tuesday},
          fiveKmTime: const Duration(minutes: 28),
        ),
        throwsArgumentError,
      );
    });

    test('rejects empty run days and weekdays outside 1 to 7', () {
      for (final days in [
        <int>{},
        {0},
        {8},
      ]) {
        expect(
          () => PlanSettings(
            week1Monday: PlanDate(2026, 11, 30),
            runWalkStart: PlanDate(2026, 12, 1),
            runDays: days,
            fiveKmTime: const Duration(minutes: 28),
          ),
          throwsArgumentError,
        );
      }
    });
  });

  group('run/walk part', () {
    test('first run is the first main run with exact intervals', () {
      final plan = planFor(2026, 12, 15);
      expect(plan.phase, PlanPhase.active);
      expect(plan.isRestDay, isFalse);
      expect(plan.runWalk!.kind, RunWalkKind.main);
      expect(
        plan.runWalk!.interval,
        const RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
      );
    });

    test('later runs alternate and take the next table entries', () {
      expect(planFor(2026, 12, 16).runWalk!.kind, RunWalkKind.easy);
      expect(
        planFor(2026, 12, 17).runWalk!.interval,
        const RunWalkInterval(repeats: 8, runSeconds: 60, walkSeconds: 120),
      );
      // Saturday after the rest day Friday: the second easy run.
      final saturday = planFor(2026, 12, 19).runWalk!;
      expect(saturday.kind, RunWalkKind.easy);
      expect(
        saturday.interval,
        const RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120),
      );
    });

    test('Friday and Monday are rest days inside the plan', () {
      for (final plan in [planFor(2026, 12, 18), planFor(2026, 12, 21)]) {
        expect(plan.phase, PlanPhase.active);
        expect(plan.isRestDay, isTrue);
        expect(plan.runWalk, isNull);
      }
    });

    test('before the start there is no run and no rest day', () {
      final plan = planFor(2026, 12, 14);
      expect(plan.phase, PlanPhase.beforeStart);
      expect(plan.runWalk, isNull);
      expect(plan.isRestDay, isFalse);
    });

    test('the last run of the tables is the 12th', () {
      final plan = planFor(2026, 12, 30);
      expect(plan.phase, PlanPhase.active);
      expect(plan.runWalk!.kind, RunWalkKind.easy);
      expect(plan.runWalk!.interval, easyRunProgression.last);
    });

    test('after the tables are used up the plan has ended', () {
      final plan = planFor(2026, 12, 31);
      expect(plan.phase, PlanPhase.ended);
      expect(plan.runWalk, isNull);
      expect(plan.isRestDay, isFalse);
    });

    test('agrees with generateRunWalkPlan day by day', () {
      final generated = generateRunWalkPlan(
        start: settings.runWalkStart,
        end: PlanDate(2026, 12, 30),
        runDays: settings.runDays,
      );
      for (final day in generated) {
        expect(
          dayPlanFor(day.date, settings).runWalk,
          day.session,
          reason: '${day.date}',
        );
      }
    });
  });

  group('morning routine', () {
    test('is on the days of morningRoutineDays for the run days', () {
      final days = [for (var d = 14; d <= 20; d++) planFor(2026, 12, d)];
      expect(days.map((p) => p.morningRoutine != null), [
        true, // Mon
        false,
        false,
        false,
        true, // Fri
        false,
        false,
      ]);
    });

    test('follows other run days', () {
      final threeRunDays = PlanSettings(
        week1Monday: settings.week1Monday,
        runWalkStart: settings.runWalkStart,
        runDays: const {DateTime.tuesday, DateTime.thursday, DateTime.saturday},
        fiveKmTime: settings.fiveKmTime,
      );
      final routineWeekdays = [
        for (var d = 14; d <= 20; d++)
          if (dayPlanFor(PlanDate(2026, 12, d), threeRunDays).morningRoutine !=
              null)
            PlanDate(2026, 12, d).weekday,
      ];
      expect(routineWeekdays, [DateTime.monday, DateTime.friday]);
    });

    test('uses the plan week of the day', () {
      // 14.12. is in week 3 (level 3), 21.12. is in week 4 (deload).
      expect(planFor(2026, 12, 14).morningRoutine, morningRoutine(3));
      expect(planFor(2026, 12, 18).morningRoutine, morningRoutine(3));
      expect(planFor(2026, 12, 21).morningRoutine, morningRoutine(4));
      expect(planFor(2026, 12, 21).morningRoutine!.isReduced, isTrue);
    });

    test('works on a rest day and before the run/walk start', () {
      expect(planFor(2026, 12, 14).phase, PlanPhase.beforeStart);
      expect(planFor(2026, 12, 14).morningRoutine, isNotNull);
      expect(planFor(2026, 12, 21).isRestDay, isTrue);
      expect(planFor(2026, 12, 21).morningRoutine, isNotNull);
    });

    test('covers preparation weeks -4 to -1 and main weeks up to 29', () {
      expect(planFor(2026, 11, 2).morningRoutine, morningRoutine(-4));
      expect(planFor(2027, 6, 14).morningRoutine, morningRoutine(29));
    });

    test('is not scheduled outside the plan weeks', () {
      expect(planFor(2026, 10, 26).morningRoutine, isNull); // week -5
      expect(planFor(2027, 6, 21).morningRoutine, isNull); // week 30
    });
  });

  group('skipped runs (EIS-66)', () {
    test('the skipped day keeps its session and reports the adaptation', () {
      final skipped = {PlanDate(2026, 12, 15)};
      final day = dayPlanFor(
        PlanDate(2026, 12, 15),
        settings,
        skipped: skipped,
      );

      expect(day.skip, SkipAdaptation.repeat);
      expect(day.runWalk, planFor(2026, 12, 15).runWalk);
    });

    test('the next run day repeats the skipped session', () {
      final skipped = {PlanDate(2026, 12, 15)};
      final next = dayPlanFor(
        PlanDate(2026, 12, 16),
        settings,
        skipped: skipped,
      );

      expect(next.skip, isNull);
      expect(next.runWalk, planFor(2026, 12, 15).runWalk);
    });

    test('dayPlansForWeek equals dayPlanFor day by day with skips', () {
      final skipped = {PlanDate(2026, 12, 16), PlanDate(2026, 12, 19)};
      final monday = PlanDate(2026, 12, 14);
      final week = dayPlansForWeek(monday, settings, skipped: skipped);

      for (var i = 0; i < 7; i++) {
        final single = dayPlanFor(
          monday.addDays(i),
          settings,
          skipped: skipped,
        );
        expect(week[i].runWalk, single.runWalk, reason: 'day $i');
        expect(week[i].skip, single.skip, reason: 'day $i');
      }
    });
  });
}
