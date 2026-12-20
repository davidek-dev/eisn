import 'package:eisn/features/plan/domain/morning_routine_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mon = DateTime.monday;
  const tue = DateTime.tuesday;
  const wed = DateTime.wednesday;
  const thu = DateTime.thursday;
  const fri = DateTime.friday;
  const sat = DateTime.saturday;
  const sun = DateTime.sunday;

  group('morningRoutineDays', () {
    test('5 run days (Tue, Wed, Thu, Sat, Sun): the two rest days', () {
      expect(morningRoutineDays({tue, wed, thu, sat, sun}), {mon, fri});
    });

    test('3 run days: two rest days, as far apart as possible', () {
      expect(morningRoutineDays({tue, thu, sat}), {mon, fri});
    });

    test('2 run days', () {
      expect(morningRoutineDays({tue, fri}), {mon, thu});
    });

    test('1 run day', () {
      expect(morningRoutineDays({wed}), {mon, thu});
    });

    test('6 run days: the one rest day plus a run day, after the run', () {
      expect(morningRoutineDays({mon, tue, wed, thu, sat, sun}), {mon, fri});
    });

    test('7 run days: two run days', () {
      expect(morningRoutineDays({mon, tue, wed, thu, fri, sat, sun}), {
        mon,
        thu,
      });
    });

    test('always two days a week, never on consecutive days', () {
      // Every non-empty set of run days.
      for (var mask = 1; mask < 128; mask++) {
        final runDays = {
          for (var d = 1; d <= 7; d++)
            if (mask & (1 << (d - 1)) != 0) d,
        };
        final days = morningRoutineDays(runDays).toList()..sort();
        expect(days, hasLength(2), reason: '$runDays');
        final gap = days[1] - days[0];
        expect(gap >= 2 && gap <= 5, isTrue, reason: '$runDays -> $days');
      }
    });

    test('uses two rest days whenever they are not consecutive', () {
      for (var mask = 1; mask < 128; mask++) {
        final runDays = {
          for (var d = 1; d <= 7; d++)
            if (mask & (1 << (d - 1)) != 0) d,
        };
        final rest = [
          for (var d = 1; d <= 7; d++)
            if (!runDays.contains(d)) d,
        ];
        var hasPair = false;
        for (final a in rest) {
          for (final b in rest.where((b) => b > a)) {
            final gap = b - a < 7 - (b - a) ? b - a : 7 - (b - a);
            if (gap >= 2) hasPair = true;
          }
        }
        if (!hasPair) continue;
        expect(
          morningRoutineDays(runDays).intersection(runDays),
          isEmpty,
          reason: '$runDays',
        );
      }
    });

    test('does not depend on the order of the input', () {
      expect(morningRoutineDays({sun, sat, thu, wed, tue}), {mon, fri});
    });
  });
}
