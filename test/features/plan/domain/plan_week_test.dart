import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_week.dart';
import 'package:flutter_test/flutter_test.dart';

import 'local_time_zone.dart';

void main() {
  // Monday of week 1 in the reference masterplan (gen.py, W1_MON).
  final week1Monday = PlanDate(2026, 11, 30);

  group('isDeloadWeek', () {
    test('is true for every 4th main week up to 24', () {
      for (final week in [4, 8, 12, 16, 20, 24]) {
        expect(isDeloadWeek(week), isTrue, reason: 'week $week');
      }
    });

    test('is false for all other weeks, including taper week 28', () {
      for (final week in [-4, -3, -2, -1, 1, 2, 3, 5, 11, 23, 25, 27, 28]) {
        expect(isDeloadWeek(week), isFalse, reason: 'week $week');
      }
    });
  });

  group('isReducedWeek', () {
    test('covers deload weeks and every week from 28 on', () {
      for (final week in [4, 8, 12, 16, 20, 24, 28, 29]) {
        expect(isReducedWeek(week), isTrue, reason: 'week $week');
      }
    });

    test('is false for normal weeks', () {
      for (final week in [-4, -1, 1, 3, 5, 25, 27]) {
        expect(isReducedWeek(week), isFalse, reason: 'week $week');
      }
    });
  });

  group('mondayOfPlanWeek', () {
    test('maps week 1 to the anchor Monday', () {
      expect(
        mondayOfPlanWeek(1, week1Monday: week1Monday),
        PlanDate(2026, 11, 30),
      );
    });

    test('skips week 0: week -1 is the week right before week 1', () {
      expect(
        mondayOfPlanWeek(-1, week1Monday: week1Monday),
        PlanDate(2026, 11, 23),
      );
      expect(
        mondayOfPlanWeek(-4, week1Monday: week1Monday),
        PlanDate(2026, 11, 2),
      );
    });

    test('counts forward across the DST change', () {
      expect(
        mondayOfPlanWeek(18, week1Monday: week1Monday),
        PlanDate(2027, 3, 29),
      );
    });

    test('rejects week 0', () {
      expect(
        () => mondayOfPlanWeek(0, week1Monday: week1Monday),
        throwsArgumentError,
      );
    });

    test('rejects an anchor that is not a Monday', () {
      expect(
        () => mondayOfPlanWeek(1, week1Monday: PlanDate(2026, 12, 1)),
        throwsArgumentError,
      );
    });
  });

  group('planWeekIndex', () {
    test('returns 1 for every day of the anchor week', () {
      for (var day = 30; day <= 36; day++) {
        expect(
          planWeekIndex(
            PlanDate(2026, 11, 30).addDays(day - 30),
            week1Monday: week1Monday,
          ),
          1,
        );
      }
    });

    test('jumps from -1 to 1 at the anchor Monday', () {
      expect(
        planWeekIndex(PlanDate(2026, 11, 29), week1Monday: week1Monday),
        -1,
      );
      expect(
        planWeekIndex(PlanDate(2026, 11, 30), week1Monday: week1Monday),
        1,
      );
    });

    // 00:30 local on the anchor Monday is still Sunday in UTC east of
    // Greenwich. Reading the UTC date would give week -1. Skipped where it
    // cannot bite; CI runs with TZ=Europe/Berlin.
    final mondayAfterMidnight = DateTime(2026, 11, 30, 0, 30);
    test('a UTC now just after local midnight on Monday is the new week', () {
      final now = mondayAfterMidnight.toUtc();
      expect(now.day, 29, reason: 'precondition: UTC is still Sunday');
      expect(
        planWeekIndex(PlanDate.fromLocal(now), week1Monday: week1Monday),
        1,
      );
    }, skip: skipUnlessEastOfUtc(mondayAfterMidnight));

    test('Sunday just before local midnight is still the old week', () {
      final now = DateTime(2026, 12, 6, 23, 59).toUtc();
      expect(
        planWeekIndex(PlanDate.fromLocal(now), week1Monday: week1Monday),
        1,
      );
      expect(planWeekIndex(PlanDate(2026, 12, 7), week1Monday: week1Monday), 2);
    });

    test('returns -4 for the first preparation week', () {
      expect(
        planWeekIndex(PlanDate(2026, 11, 4), week1Monday: week1Monday),
        -4,
      );
    });

    test('is the inverse of mondayOfPlanWeek', () {
      for (final week in [-4, -3, -2, -1, 1, 2, 17, 18, 29]) {
        final monday = mondayOfPlanWeek(week, week1Monday: week1Monday);
        expect(planWeekIndex(monday, week1Monday: week1Monday), week);
      }
    });
  });
}
