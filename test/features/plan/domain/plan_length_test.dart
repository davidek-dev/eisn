import 'dart:math' as math;

import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/pace_model.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_length.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';
import 'package:eisn/features/plan/domain/run_walk_extension.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:flutter_test/flutter_test.dart';

/// Run seconds of a day: what the plan counts for the load limits.
int _runSeconds(RunWalkDay day) {
  final interval = day.session?.interval;
  return interval == null ? 0 : interval.repeats * interval.runSeconds;
}

void main() {
  // Tuesday 15.12.2026, the owner's start.
  final start = PlanDate(2026, 12, 15);
  const fiveKm = Duration(minutes: 28);
  final paces = RunPaces.fromFiveKm(fiveKm);

  PlanSettings settingsFor(
    Set<int> runDays,
    RaceDistance distance, {
    PlanDate? end,
    int extraWeeks = 0,
  }) {
    final base = PlanSettings(
      week1Monday: PlanDate(2026, 11, 30),
      runWalkStart: start,
      runDays: runDays,
      fiveKmTime: fiveKm,
    );
    final limits = base.lengthLimits(distance);
    return base.withGoal(
      distance,
      end ?? limits.endOfWeeks(start, limits.minWeeks + extraWeeks),
    );
  }

  List<RunWalkDay> plan(PlanSettings s, {Set<PlanDate> skipped = const {}}) =>
      generateRunWalkPlan(
        start: s.runWalkStart,
        end: s.endDate!,
        runDays: s.runDays,
        skipped: skipped,
        extension: s.extension,
      );

  group('run time of the extension', () {
    test('peak long run is the distance at the middle easy pace', () {
      final easy =
          (paces.easyFastSecondsPerKm + paces.easySlowSecondsPerKm) / 2;

      expect(
        peakLongRunSeconds(RaceDistance.fiveKm, paces),
        (5 * easy).floor(),
      );
      expect(
        peakLongRunSeconds(RaceDistance.halfMarathon, paces),
        (21.0975 * 0.76 * easy).floor(),
      );
    });

    test('grows by at most 10 % a week, deload weeks step back', () {
      final extension = RunWalkExtension(
        endDate: PlanDate(2027, 3, 28),
        peakSeconds: 1600,
      );
      final weeks = extension.longRunSeconds(PlanDate(2027, 1, 4));

      expect(weeks, hasLength(12));
      final loading = weeks.length - taperWeeks;
      var chain = weeks.first;
      var deloads = 0;
      for (var week = 1; week < loading; week++) {
        if (isDeloadExtensionWeek(week, loading, 1)) {
          deloads++;
          expect(weeks[week], (chain * deloadShare).floor(), reason: '$week');
        } else {
          expect(weeks[week], greaterThanOrEqualTo(chain), reason: '$week');
          expect(weeks[week], lessThanOrEqualTo(chain * 1.1), reason: '$week');
          chain = weeks[week];
        }
      }
      expect(deloads, 2);
      expect(chain, inInclusiveRange(1450, 1600));
    });

    test('the first and the last loading week are never deload weeks', () {
      for (var number = 1; number <= 8; number++) {
        expect(isDeloadExtensionWeek(0, 10, number), isFalse);
        expect(isDeloadExtensionWeek(9, 10, number), isFalse);
      }
    });

    test('the taper is 41 and 60 % below the peak week', () {
      final extension = RunWalkExtension(
        endDate: PlanDate(2027, 3, 28),
        peakSeconds: 1600,
      );
      final weeks = extension.longRunSeconds(PlanDate(2027, 1, 4));
      final peak = weeks[weeks.length - 3];

      expect(weeks[weeks.length - 2], (peak * 0.59).floor());
      expect(weeks.last, (peak * 0.40).floor());
    });

    test('a longer plan grows more gently, to the same peak', () {
      const peak = 1600;
      final short = RunWalkExtension(
        endDate: PlanDate(2027, 4, 25),
        peakSeconds: peak,
      ).longRunSeconds(PlanDate(2027, 1, 4));
      final long = RunWalkExtension(
        endDate: PlanDate(2027, 6, 27),
        peakSeconds: peak,
      ).longRunSeconds(PlanDate(2027, 1, 4));

      expect(long.length, greaterThan(short.length));
      expect(
        long[1] - long[0],
        lessThan(short[1] - short[0]),
        reason: 'smaller steps',
      );
      expect(long[long.length - 3], closeTo(short[short.length - 3], 40));
    });

    test('a plan too short for the peak stays below it, never speeds up', () {
      final extension = RunWalkExtension(
        endDate: PlanDate(2027, 1, 24),
        peakSeconds: 3000,
      );
      final weeks = extension.longRunSeconds(PlanDate(2027, 1, 4));

      expect(weeks, hasLength(3));
      expect(weeks.first, lessThanOrEqualTo(referenceLongRunSeconds * 1.1));
      expect(weeks.reduce(math.max), lessThan(3000));
    });

    test('has no weeks when the end is before the first week', () {
      final extension = RunWalkExtension(
        endDate: PlanDate(2027, 1, 3),
        peakSeconds: 2000,
      );

      expect(extension.longRunSeconds(PlanDate(2027, 1, 4)), isEmpty);
    });
  });

  group('length limits', () {
    test('the minimum for 5 km from the owner start is 25 weeks', () {
      // 2 weeks of reference runs (13th run on Thursday 31.12.), a first
      // extension week held low by the handover, loading weeks to the peak
      // of 2212 s, 2 taper weeks. The numbers are the engine's, see
      // docs/sources/plan-length.md.
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final limits = s.lengthLimits(RaceDistance.fiveKm);

      expect(limits.minWeeks, 25);
      expect(limits.maxWeeks, 50);
      expect(limits.earliestEnd(start), PlanDate(2027, 5, 31));
      expect(limits.endOfWeeks(start, 25), PlanDate(2027, 6, 6));
    });

    test('longer distances need longer plans', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final weeks = [
        for (final d in RaceDistance.values) s.lengthLimits(d).minWeeks,
      ];

      expect(weeks, [...weeks]..sort());
      expect(weeks.toSet(), hasLength(4));
    });

    test('allows only dates in the suggested range', () {
      final limits = settingsFor(const {
        2,
        3,
        4,
        6,
        7,
      }, RaceDistance.fiveKm).lengthLimits(RaceDistance.fiveKm);

      expect(limits.allows(start, PlanDate(2027, 5, 30)), isFalse);
      expect(limits.allows(start, PlanDate(2027, 5, 31)), isTrue);
      expect(limits.allows(start, limits.endOfWeeks(start, 50)), isTrue);
      expect(limits.allows(start, limits.endOfWeeks(start, 51)), isFalse);
    });

    test('the minimum plan reaches the peak long run', () {
      for (final distance in RaceDistance.values) {
        final s = settingsFor(const {2, 3, 4, 6, 7}, distance);
        final longest = plan(s).map(_runSeconds).reduce(math.max);
        final peak = s.extension!.peakSeconds;

        expect(longest, lessThanOrEqualTo(peak), reason: distance.name);
        expect(
          longest,
          greaterThanOrEqualTo(peak * 0.97),
          reason: distance.name,
        );
      }
    });
  });

  group('load limits in the generated plan', () {
    /// Run seconds done in the seven days from [from]; skipped runs are not
    /// done.
    int window(
      List<RunWalkDay> days,
      PlanDate from, {
      Set<PlanDate> skipped = const {},
    }) => days
        .where(
          (d) =>
              !d.date.isBefore(from) &&
              d.date.isBefore(from.addDays(7)) &&
              !skipped.contains(d.date),
        )
        .map(_runSeconds)
        .fold(0, (a, b) => a + b);

    /// The checks of OD-1, OD-2 and OD-11 on the extension part of [days],
    /// from the first extension run on, the handover included.
    void expectWithinLimits(
      List<RunWalkDay> days, {
      Set<PlanDate> skipped = const {},
      String? reason,
    }) {
      // The reference tables hold 12 runs; the 13th is the first of the
      // extension.
      var firstExtensionRun = -1;
      var runs = 0;
      for (var i = 0; i < days.length && firstExtensionRun < 0; i++) {
        if (days[i].session != null && ++runs == 13) firstExtensionRun = i;
      }
      expect(firstExtensionRun, isNonNegative, reason: reason);
      final extensionStart = days[firstExtensionRun].date;

      // OD-2: no run more than 10 % over the longest run done in 30 days.
      for (final day in days.skip(firstExtensionRun)) {
        if (day.session == null) continue;
        final longest = days
            .where(
              (d) =>
                  d.date.isBefore(day.date) &&
                  !d.date.isBefore(day.date.addDays(-30)) &&
                  !skipped.contains(d.date),
            )
            .map(_runSeconds)
            .fold(0, math.max);
        if (longest == 0) continue;
        expect(
          _runSeconds(day),
          lessThanOrEqualTo(longest * 1.1 + 17),
          reason: '$reason ${day.date}',
        );
      }

      // The 12 reference runs are not held to the limits (OD-1, OD-2). A
      // window in which they alone are above the limit cannot be fixed by
      // the extension.
      final referenceDays = <PlanDate>{};
      for (final d in days) {
        if (d.session != null && referenceDays.length < 12) {
          referenceDays.add(d.date);
        }
      }
      int referenceOnly(PlanDate from) => window(
        days.where((d) => referenceDays.contains(d.date)).toList(),
        from,
        skipped: skipped,
      );

      // OD-1 and OD-11: the seven days up to a run are at most 10 % more
      // than the most done in any seven days of the last 30 (handover,
      // after a deload week and after skipped runs). The slack is the
      // rounding of the runs to 15 s.
      for (
        var to = extensionStart;
        !to.isAfter(days.last.date);
        to = to.addDays(1)
      ) {
        if (!days.any((d) => d.date == to && d.session != null)) continue;
        if (skipped.contains(to)) continue;
        final now = window(days, to.addDays(-6), skipped: skipped);
        final most = [
          for (var i = 1; i <= 30; i++)
            window(days, to.addDays(-i - 6), skipped: skipped),
        ].reduce(math.max);
        if (most > 0 && referenceOnly(to.addDays(-6)) <= most * 1.1) {
          expect(
            now,
            lessThanOrEqualTo(most * 1.1 + 120),
            reason: '$reason $to',
          );
        }
      }

      // The calendar weeks around the handover.
      if (skipped.isEmpty) {
        final monday = mondayOf(extensionStart);
        final before = window(days, monday.addDays(-7));
        final week0 = window(days, monday);
        final week1 = window(days, monday.addDays(7));
        if (referenceOnly(monday) <= before * 1.1) {
          expect(week0, lessThanOrEqualTo(before * 1.1 + 120), reason: reason);
        }
        expect(week1, lessThanOrEqualTo(week0 * 1.1 + 120), reason: reason);
      }
    }

    test('every set of run days, minimum 5 km plan', () {
      for (var mask = 1; mask < 128; mask++) {
        final runDays = {
          for (var d = 1; d <= 7; d++)
            if (mask & (1 << (d - 1)) != 0) d,
        };
        final s = settingsFor(runDays, RaceDistance.fiveKm);
        expectWithinLimits(plan(s), reason: 'run days $runDays');
      }
    });

    test('no calendar week passes 10 % over the last loading week', () {
      // OD-11 without an allowance: all 127 sets of run days, all distances,
      // the minimum plan and a plan 6 weeks longer. The reference weeks and
      // the handover week are exempt (OD-1, OD-2).
      for (final distance in RaceDistance.values) {
        for (final extra in [0, 6]) {
          for (var mask = 1; mask < 128; mask++) {
            final runDays = {
              for (var d = 1; d <= 7; d++)
                if (mask & (1 << (d - 1)) != 0) d,
            };
            final s = settingsFor(runDays, distance, extraWeeks: extra);
            final days = plan(s);
            final first = mondayOf(
              days.where((d) => d.session != null).skip(12).first.date,
            );
            var loading = window(days, first);
            for (
              var monday = first.addDays(7);
              !monday.addDays(6).isAfter(s.endDate!);
              monday = monday.addDays(7)
            ) {
              final total = window(days, monday);
              final reason = '${distance.name} $runDays +$extra $monday';
              expect(total, lessThanOrEqualTo(loading * 1.1), reason: reason);
              if (total >= loading) loading = total;
            }
          }
        }
      }
    });

    test('a long plan for every distance, 3 and 6 run days', () {
      for (final distance in RaceDistance.values) {
        for (final runDays in [
          const {2, 4, 7},
          const {1, 2, 3, 4, 6, 7},
        ]) {
          final s = settingsFor(runDays, distance, extraWeeks: 9);
          expectWithinLimits(plan(s), reason: '${distance.name} $runDays');
        }
      }
    });

    test(
      'weeks grow by at most 10 % over the last loading week, with deloads',
      () {
        for (final runDays in [
          const {2, 3, 4, 6, 7},
          const {2, 4, 7},
          const {1, 2, 3, 4, 5, 6, 7},
          const {7},
        ]) {
          final s = settingsFor(
            runDays,
            RaceDistance.halfMarathon,
            extraWeeks: 6,
          );
          final days = plan(s);
          final first = mondayOf(
            days.where((d) => d.session != null).skip(12).first.date,
          );
          final totals = <int>[];
          final numbers = <int>[];
          for (
            var monday = first.addDays(7);
            !monday.addDays(6).isAfter(s.endDate!);
            monday = monday.addDays(7)
          ) {
            totals.add(window(days, monday));
            numbers.add(weeksBetween(start, monday));
          }
          var loading = window(days, first);
          var deloads = 0;
          for (var i = 0; i < totals.length; i++) {
            final isDeload =
                numbers[i] % 4 == 0 && totals[i] < math.max(loading, 1);
            final isTaper = i >= totals.length - 2;
            if (isDeload) {
              deloads++;
              expect(
                totals[i],
                lessThan(loading),
                reason: '$runDays week ${numbers[i]}',
              );
            } else {
              expect(
                totals[i],
                lessThanOrEqualTo(loading * 1.1),
                reason: '$runDays week ${numbers[i]}',
              );
              if (!isTaper) loading = math.max(loading, totals[i]);
            }
          }
          expect(deloads, greaterThan(0), reason: '$runDays');
        }
      },
    );

    test('the long run is the last run day of the week, the rest are easy', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final days = plan(s);
      final extensionDays = days.skip(16);

      for (final day in extensionDays.where((d) => d.session != null)) {
        expect(
          day.session!.kind,
          day.date.weekday == DateTime.sunday
              ? RunWalkKind.main
              : RunWalkKind.easy,
          reason: '${day.date}',
        );
      }
    });

    test('skipped runs are not made up and not counted as done', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final base = plan(s);
      // Skip every run of three weeks in the middle of the extension.
      final skipped = {
        for (final d in base)
          if (d.session != null &&
              !d.date.isBefore(PlanDate(2027, 1, 18)) &&
              d.date.isBefore(PlanDate(2027, 2, 8)))
            d.date,
      };
      final days = plan(s, skipped: skipped);

      expectWithinLimits(days, skipped: skipped, reason: 'three weeks');
      expect(
        days.where((d) => skipped.contains(d.date)).map((d) => d.skip),
        everyElement(SkipAdaptation.carryOn),
      );
    });

    test('a week or two without runs does not make the next week a jump', () {
      for (final weeks in [1, 2]) {
        for (final runDays in [
          const {2, 3, 4, 6, 7},
          const {2, 4, 7},
          const {1, 2, 3, 4, 5, 6, 7},
        ]) {
          final s = settingsFor(runDays, RaceDistance.fiveKm);
          final skipped = {
            for (final d in plan(s))
              if (d.session != null &&
                  !d.date.isBefore(PlanDate(2027, 1, 25)) &&
                  d.date.isBefore(PlanDate(2027, 1, 25).addDays(7 * weeks)))
                d.date,
          };
          expectWithinLimits(
            plan(s, skipped: skipped),
            skipped: skipped,
            reason: '$weeks weeks off, $runDays',
          );
        }
      }
    });

    test('a single skipped long run does not make the week after a jump', () {
      for (final runDays in [
        const {2, 3, 4, 6, 7},
        const {1, 2, 3, 4, 5, 6, 7},
      ]) {
        final s = settingsFor(runDays, RaceDistance.fiveKm);
        final lastDay = runDays.reduce(math.max);
        final skipped = {
          for (final d in plan(s))
            if (d.session != null &&
                d.date.weekday == lastDay &&
                !d.date.isBefore(PlanDate(2027, 1, 25)) &&
                d.date.isBefore(PlanDate(2027, 2, 8)))
              d.date,
        };
        expectWithinLimits(
          plan(s, skipped: skipped),
          skipped: skipped,
          reason: 'long runs skipped, $runDays',
        );
      }
    });

    test('after 31 days without a run the first run is a short one', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.halfMarathon);
      final base = plan(s);
      final skipped = {
        for (final d in base)
          if (d.session != null &&
              !d.date.isBefore(PlanDate(2027, 2, 1)) &&
              d.date.isBefore(PlanDate(2027, 3, 8)))
            d.date,
      };
      final days = plan(s, skipped: skipped);

      final back = days.firstWhere(
        (d) => d.session != null && !d.date.isBefore(PlanDate(2027, 3, 8)),
      );
      expect(_runSeconds(back), lessThanOrEqualTo(360));
    });

    test('the default end of a plan is a Sunday with the whole taper', () {
      final s = PlanSettings(
        week1Monday: PlanDate(2026, 11, 30),
        runWalkStart: start,
        runDays: const {2, 3, 4, 6, 7},
        fiveKmTime: fiveKm,
      ).withSetup(PlanSetup(runDays: {2, 3, 4, 6, 7}, runWalkStart: start));

      expect(s.endDate, PlanDate(2027, 6, 6));
      expect(s.endDate!.weekday, DateTime.sunday);
    });

    test('a plan with the same end date ends after it', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);

      expect(
        () => generateRunWalkPlan(
          start: start,
          end: s.endDate!.addDays(1),
          runDays: s.runDays,
          extension: s.extension,
        ),
        throwsStateError,
      );
      expect(dayPlanFor(s.endDate!, s).phase, PlanPhase.active);
      expect(dayPlanFor(s.endDate!.addDays(1), s).phase, PlanPhase.ended);
    });

    test('week plans end with the plan too', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final lastMonday = mondayOf(s.endDate!);
      final week = dayPlansForWeek(lastMonday.addDays(7), s);

      expect(week.every((d) => d.phase == PlanPhase.ended), isTrue);
    });

    test('without a goal the plan still ends after the 12 runs', () {
      final s = PlanSettings(
        week1Monday: PlanDate(2026, 11, 30),
        runWalkStart: start,
        runDays: const {2, 3, 4, 6, 7},
        fiveKmTime: fiveKm,
      );

      expect(s.extension, isNull);
      expect(dayPlanFor(PlanDate(2026, 12, 30), s).phase, PlanPhase.active);
      expect(dayPlanFor(PlanDate(2026, 12, 31), s).phase, PlanPhase.ended);
    });

    test('with a goal the 13th run is the first extension run', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final thirteenth = dayPlanFor(PlanDate(2026, 12, 31), s);

      expect(thirteenth.phase, PlanPhase.active);
      expect(thirteenth.runWalk, isNotNull);
      // The week of 28.12. is the first extension week: Thursday is easy.
      expect(thirteenth.runWalk!.kind, RunWalkKind.easy);
      expect(
        _runSeconds(RunWalkDay(thirteenth.date, thirteenth.runWalk)),
        lessThanOrEqualTo(540 * 1.1),
      );
    });
  });

  group('session shape', () {
    test('short runs are blocks of at most 10 min with a 3 min walk', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final blocks = plan(s)
          .skip(16)
          .where((d) => d.session != null)
          .map((d) => d.session!.interval)
          .where((i) => i.walkSeconds != 0);

      expect(blocks, isNotEmpty);
      for (final i in blocks) {
        expect(i.runSeconds, lessThanOrEqualTo(600));
        expect(i.walkSeconds, 180);
      }
    });

    test('run times of the extension are whole 15 s', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.marathon);
      final intervals = plan(s)
          .skip(16)
          .where((d) => d.session != null)
          .map((d) => d.session!.interval);

      expect(intervals, isNotEmpty);
      for (final i in intervals) {
        expect(i.runSeconds % 15, 0, reason: '$i');
      }
    });

    test('from 30 min the run has no walk break', () {
      final s = settingsFor(const {2, 3, 4, 6, 7}, RaceDistance.fiveKm);
      final long = plan(s)
          .where((d) => d.session != null)
          .map((d) => d.session!.interval)
          .where((i) => i.repeats * i.runSeconds >= 1800);

      expect(long, isNotEmpty);
      expect(long.every((i) => i.repeats == 1 && i.walkSeconds == 0), isTrue);
    });
  });
}
