import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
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
      // The tables hold 12 runs per kind, so a week far ahead has ended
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

    test('week 4 is a deload week with the deload focus', () {
      // Week 4 starts on Monday 21.12.2026.
      final week = weekOf(PlanDate(2026, 12, 22));
      expect(week.weekIndex, 4);
      expect(week.isDeload, isTrue);
      expect(week.isReduced, isTrue);
      expect(week.focus, WeekFocus.deload);
    });

    test('weeks from 28 on are reduced but not deload (taper)', () {
      final week = weekOf(PlanDate(2026, 11, 30).addDays(27 * 7));
      expect(week.weekIndex, 28);
      expect(week.isDeload, isFalse);
      expect(week.isReduced, isTrue);
      expect(week.focus, WeekFocus.taper);
    });
  });
}
