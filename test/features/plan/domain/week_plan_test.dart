import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_length.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
import 'package:eisn/features/plan/domain/run_walk_extension.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:eisn/features/plan/domain/week_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Week 1 starts Monday 30.11.2026. The run/walk plan starts on Tuesday
  // 15.12. (week 3) and runs Tuesday to Thursday plus the weekend.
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

  WeekPlan weekOf(PlanDate day) => weekPlanFor(day, settings);

  group('dayPlansForWeek', () {
    test('matches dayPlanFor for every day of the week', () {
      final monday = PlanDate(2026, 12, 14);
      final days = dayPlansForWeek(monday, settings);

      expect(days, hasLength(7));
      for (var i = 0; i < 7; i++) {
        final expected = dayPlanFor(monday.addDays(i), settings);
        expect(days[i].date, expected.date);
        expect(days[i].phase, expected.phase);
        expect(days[i].runWalk, expected.runWalk);
        expect(
          days[i].morningRoutine?.totalMinutes,
          expected.morningRoutine?.totalMinutes,
        );
      }
    });

    test('matches dayPlanFor where the progression tables run out', () {
      // The tables hold 6 runs per kind, so a week far ahead has ended
      // days.
      final monday = PlanDate(2027, 2, 1);
      final days = dayPlansForWeek(monday, settings);
      for (var i = 0; i < 7; i++) {
        final expected = dayPlanFor(monday.addDays(i), settings);
        expect(days[i].phase, expected.phase);
        expect(days[i].runWalk, expected.runWalk);
      }
      expect(days.any((d) => d.phase == PlanPhase.ended), isTrue);
    });

    test('rejects a start that is not a Monday', () {
      expect(
        () => dayPlansForWeek(PlanDate(2026, 12, 15), settings),
        throwsArgumentError,
      );
    });
  });

  group('weekPlanFor', () {
    test('starts on Monday whichever day of the week is given', () {
      for (var d = 14; d <= 20; d++) {
        final week = weekOf(PlanDate(2026, 12, d));
        expect(week.monday, PlanDate(2026, 12, 14));
        expect(week.days.first.date, PlanDate(2026, 12, 14));
        expect(week.days.last.date, PlanDate(2026, 12, 20));
      }
    });

    test('reads the week index from week 1', () {
      expect(weekOf(PlanDate(2026, 12, 2)).weekIndex, 1);
      expect(weekOf(PlanDate(2026, 12, 17)).weekIndex, 3);
      expect(weekOf(PlanDate(2026, 11, 25)).weekIndex, -1);
    });

    test('sums the minutes of the planned runs', () {
      final week = weekOf(PlanDate(2026, 12, 17));
      final runs = week.days.map((d) => d.runWalk).nonNulls;

      expect(runs, hasLength(5)); // Tue to Thu, Sat, Sun
      expect(week.plannedMinutes, runs.fold(0, (s, r) => s + r.totalMinutes));
      expect(week.plannedMinutes, greaterThan(0));
    });

    test('a week before the plan start has no minutes and no focus', () {
      final week = weekOf(PlanDate(2026, 12, 2));
      expect(week.plannedMinutes, 0);
      expect(week.focus, isNull);
    });

    test('a week with runs is a build week', () {
      final week = weekOf(PlanDate(2026, 12, 17));
      expect(week.isDeload, isFalse);
      expect(week.isReduced, isFalse);
      expect(week.focus, WeekFocus.build);
    });

    test('week 4 is scheduled as deload but is not lighter: build', () {
      // Week 4 starts on Monday 21.12.2026. mk.py has no deload week, so
      // with these settings it plans as many minutes as week 3 or more.
      final week = weekOf(PlanDate(2026, 12, 22));
      expect(week.weekIndex, 4);
      expect(
        week.plannedMinutes,
        greaterThanOrEqualTo(week.previousPlannedMinutes),
      );
      expect(week.isDeload, isFalse);
      expect(week.isReduced, isFalse);
      expect(week.focus, WeekFocus.build);
    });

    test('the previous week is the baseline for lighter', () {
      final week3 = weekOf(PlanDate(2026, 12, 17));
      final week4 = weekOf(PlanDate(2026, 12, 22));
      expect(week4.previousPlannedMinutes, week3.plannedMinutes);
      expect(week3.previousPlannedMinutes, 0);
    });

    WeekPlan withBaseline(int weekIndex, int previous) {
      final base = weekOf(PlanDate(2026, 12, 17));
      return WeekPlan(
        monday: base.monday,
        weekIndex: weekIndex,
        days: base.days,
        previousPlannedMinutes: previous,
      );
    }

    test('a deload week lighter than the week before has the deload focus', () {
      final week = withBaseline(4, 1000);
      expect(week.isDeload, isTrue);
      expect(week.isReduced, isTrue);
      expect(week.focus, WeekFocus.deload);
    });

    test('a deload week as heavy as the week before is a build week', () {
      final week = withBaseline(
        4,
        weekOf(PlanDate(2026, 12, 17)).plannedMinutes,
      );
      expect(week.isDeload, isFalse);
      expect(week.focus, WeekFocus.build);
    });

    test('weeks from 28 on that are lighter are taper, not deload', () {
      final week = withBaseline(28, 1000);
      expect(week.isDeload, isFalse);
      expect(week.isReduced, isTrue);
      expect(week.focus, WeekFocus.taper);
      expect(withBaseline(28, 0).focus, WeekFocus.build);
    });

    test('a week where the tables run out mid-week is neither deload nor '
        'taper', () {
      // Monday 28.12.2026: the first days still have runs, the later ones
      // are past the end of the progression tables.
      final mixed = weekOf(PlanDate(2026, 12, 28));
      expect(mixed.days.any((d) => d.runWalk != null), isTrue);
      expect(mixed.days.any((d) => d.phase == PlanPhase.ended), isTrue);
      expect(mixed.hasEndedDays, isTrue);
      expect(mixed.focus, WeekFocus.build);

      // Scheduled as deload and fewer minutes than the week before, but
      // short only because the plan ends.
      for (final index in [4, 8, 28]) {
        final week = WeekPlan(
          monday: mixed.monday,
          weekIndex: index,
          days: mixed.days,
          previousPlannedMinutes: 1000,
        );
        expect(week.isLighterThanPrevious, isFalse, reason: 'week $index');
        expect(week.isDeload, isFalse, reason: 'week $index');
        expect(week.isReduced, isFalse, reason: 'week $index');
        expect(week.focus, WeekFocus.build, reason: 'week $index');
      }
    });

    test('a week without runs has no focus, even when scheduled as deload', () {
      // Week 28 of the interim plan: the progression tables are used up.
      final late = weekOf(PlanDate(2026, 11, 30).addDays(27 * 7));
      expect(late.plannedMinutes, 0);
      expect(late.focus, isNull);
      final ended = WeekPlan(
        monday: late.monday,
        weekIndex: 4,
        days: late.days,
        previousPlannedMinutes: 1000,
      );
      expect(ended.focus, isNull);
    });
  });

  group('a plan with a goal', () {
    // The shortest 5 km plan from 15.12.2026.
    final goalSettings = settings.withGoal(
      RaceDistance.fiveKm,
      settings
          .lengthLimits(RaceDistance.fiveKm)
          .shortestEnd(settings.runWalkStart),
    );
    final end = goalSettings.endDate!;

    test('the last two weeks are taper weeks, the weeks before are build', () {
      final last = weekPlanFor(end, goalSettings);
      final beforeLast = weekPlanFor(end.addDays(-7), goalSettings);
      final third = weekPlanFor(end.addDays(-14), goalSettings);

      expect(last.focus, WeekFocus.taper);
      expect(beforeLast.focus, WeekFocus.taper);
      expect(third.focus, WeekFocus.build);
    });

    test('a taper week is labelled even when the plan ends inside it', () {
      final midWeek = settings.withGoal(RaceDistance.fiveKm, end.addDays(-3));

      expect(weekPlanFor(midWeek.endDate!, midWeek).focus, WeekFocus.taper);
    });

    test('every 4th plan week of the extension is a deload week', () {
      final deloads = <int>[];
      var monday = PlanDate(2027, 1, 4);
      while (!monday.isAfter(end)) {
        final week = weekPlanFor(monday, goalSettings);
        final number = weeksBetween(goalSettings.runWalkStart, monday);
        if (week.focus == WeekFocus.deload) {
          deloads.add(number);
          expect(number % 4, 0, reason: '$monday');
          expect(week.isLighterThanPrevious, isTrue, reason: '$monday');
        } else if (number % 4 != 0) {
          expect(week.isDeload, isFalse, reason: '$monday');
        }
        monday = monday.addDays(7);
      }
      expect(deloads, isNotEmpty);
    });

    test('only weeks of the extension are deload weeks, for any run days', () {
      for (final days in [
        const {3, 7},
        const {7},
        const {1, 3, 5, 7},
        const {1, 2, 3, 4},
      ]) {
        final base = PlanSettings(
          week1Monday: goalSettings.week1Monday,
          runWalkStart: goalSettings.runWalkStart,
          runDays: days,
          fiveKmTime: goalSettings.fiveKmTime,
        );
        final limits = base.lengthLimits(RaceDistance.fiveKm);
        final settings = base.withGoal(
          RaceDistance.fiveKm,
          limits.endOfWeeks(base.runWalkStart, limits.minWeeks),
        );
        final first = mondayOf(nthRunDay(settings.runWalkStart, days, 13));
        final lastLoading = mondayOf(
          settings.endDate!,
        ).addDays(-7 * taperWeeks);
        var monday = mondayOf(settings.runWalkStart);
        var deloads = 0;
        while (!monday.isAfter(settings.endDate!)) {
          final week = weekPlanFor(monday, settings);
          if (week.focus == WeekFocus.deload) {
            deloads++;
            expect(monday.isAfter(first), isTrue, reason: '$days $monday');
            expect(
              monday.isBefore(lastLoading),
              isTrue,
              reason: '$days $monday',
            );
          }
          monday = monday.addDays(7);
        }
        expect(deloads, greaterThan(0), reason: '$days');
      }
    });

    test('the weeks of the gen.py index are not marked', () {
      // Week 4 of gen.py (22.12.2026) is plan week 2 here: no deload.
      expect(
        weekPlanFor(PlanDate(2026, 12, 21), goalSettings).isDeload,
        isFalse,
      );
    });

    test('a plan without a goal keeps the gen.py week rules', () {
      // Week 4 (22.12.) is a scheduled deload week; it is only marked when
      // lighter than the week before, which mk.py is not.
      expect(weekPlanFor(PlanDate(2026, 12, 22), settings).isDeload, isFalse);
    });
  });
}
