import 'package:eisn/features/plan/domain/plan_week.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Monday of week 1 in the reference masterplan (gen.py, W1_MON).
  final week1Monday = DateTime(2026, 11, 30);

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
        DateTime.utc(2026, 11, 30),
      );
    });

    test('skips week 0: week -1 is the week right before week 1', () {
      expect(
        mondayOfPlanWeek(-1, week1Monday: week1Monday),
        DateTime.utc(2026, 11, 23),
      );
      expect(
        mondayOfPlanWeek(-4, week1Monday: week1Monday),
        DateTime.utc(2026, 11, 2),
      );
    });

    test('counts forward across the DST change', () {
      expect(
        mondayOfPlanWeek(18, week1Monday: week1Monday),
        DateTime.utc(2027, 3, 29),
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
        () => mondayOfPlanWeek(1, week1Monday: DateTime(2026, 12, 1)),
        throwsArgumentError,
      );
    });
  });

  group('planWeekIndex', () {
    test('returns 1 for every day of the anchor week', () {
      for (var day = 30; day <= 36; day++) {
        expect(
          planWeekIndex(DateTime(2026, 11, day), week1Monday: week1Monday),
          1,
        );
      }
    });

    test('jumps from -1 to 1 at the anchor Monday', () {
      expect(
        planWeekIndex(DateTime(2026, 11, 29), week1Monday: week1Monday),
        -1,
      );
      expect(
        planWeekIndex(DateTime(2026, 11, 30), week1Monday: week1Monday),
        1,
      );
    });

    test('ignores the time of day of the injected now', () {
      expect(
        planWeekIndex(DateTime(2026, 12, 17, 23, 59), week1Monday: week1Monday),
        3,
      );
    });

    test('returns -4 for the first preparation week', () {
      expect(
        planWeekIndex(DateTime(2026, 11, 4), week1Monday: week1Monday),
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
