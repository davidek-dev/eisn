import 'package:eisn/features/plan/domain/pace_model.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RaceDistance', () {
    test('has the standard distances in meters', () {
      expect(RaceDistance.fiveKm.meters, 5000);
      expect(RaceDistance.tenKm.meters, 10000);
      expect(RaceDistance.halfMarathon.meters, 21097.5);
      expect(RaceDistance.marathon.meters, 42195);
    });
  });

  group('RunPaces.fromVdot', () {
    test('equals fromFiveKm for the VDOT of that 5 km time', () {
      final fromTest = RunPaces.fromFiveKm(const Duration(minutes: 20));
      expect(RunPaces.fromVdot(fromTest.vdot), fromTest);
    });

    test('rejects a VDOT that is not positive', () {
      expect(() => RunPaces.fromVdot(0), throwsArgumentError);
    });
  });

  group('RunningGoal', () {
    test('a 4:00 marathon has the VDOT of that race', () {
      final goal = RunningGoal(
        distance: RaceDistance.marathon,
        targetTime: const Duration(hours: 4),
      );
      expect(goal.vdot, closeTo(vdotFrom(42195, 240), 1e-9));
    });

    test('paces come from the goal VDOT, marathon pace matches the goal', () {
      final goal = RunningGoal(
        distance: RaceDistance.marathon,
        targetTime: const Duration(hours: 4),
      );
      final paces = goal.paces;
      expect(paces.vdot, goal.vdot);
      // 4:00:00 over 42.195 km is 5:41.0 per km.
      expect(paces.marathonSecondsPerKm, closeTo(240 * 60 / 42.195, 1e-6));
      expect(
        paces.easySlowSecondsPerKm,
        greaterThan(paces.easyFastSecondsPerKm),
      );
      expect(paces.thresholdSecondsPerKm, lessThan(paces.marathonSecondsPerKm));
    });

    test('a faster goal gives faster paces', () {
      final slow = RunningGoal(
        distance: RaceDistance.marathon,
        targetTime: const Duration(hours: 4, minutes: 30),
      );
      final fast = RunningGoal(
        distance: RaceDistance.marathon,
        targetTime: const Duration(hours: 4),
      );
      expect(
        fast.paces.thresholdSecondsPerKm,
        lessThan(slow.paces.thresholdSecondsPerKm),
      );
    });

    test('rejects a target time that is not positive', () {
      expect(
        () => RunningGoal(
          distance: RaceDistance.tenKm,
          targetTime: Duration.zero,
        ),
        throwsArgumentError,
      );
    });

    test('is reached by a result at the same distance at or under target', () {
      final goal = RunningGoal(
        distance: RaceDistance.marathon,
        targetTime: const Duration(hours: 4, minutes: 30),
      );
      RaceResult result(RaceDistance d, Duration t) =>
          RaceResult(distance: d, time: t, date: DateTime.utc(2027, 4, 18));
      expect(
        goal.isReachedBy(
          result(RaceDistance.marathon, const Duration(hours: 4, minutes: 30)),
        ),
        isTrue,
      );
      expect(
        goal.isReachedBy(
          result(RaceDistance.marathon, const Duration(hours: 4, minutes: 29)),
        ),
        isTrue,
      );
      expect(
        goal.isReachedBy(
          result(RaceDistance.marathon, const Duration(hours: 4, minutes: 31)),
        ),
        isFalse,
      );
      expect(
        goal.isReachedBy(
          result(RaceDistance.halfMarathon, const Duration(hours: 2)),
        ),
        isFalse,
      );
    });
  });

  group('RaceResult', () {
    test('VDOT and paces come from the result', () {
      final result = RaceResult(
        distance: RaceDistance.fiveKm,
        time: const Duration(minutes: 20),
        date: DateTime.utc(2026, 12, 1),
      );
      expect(result.vdot, closeTo(vdotFrom(5000, 20), 1e-9));
      expect(result.paces, RunPaces.fromFiveKm(const Duration(minutes: 20)));
    });

    test('rejects a time that is not positive', () {
      expect(
        () => RaceResult(
          distance: RaceDistance.fiveKm,
          time: Duration.zero,
          date: DateTime.utc(2026, 12, 1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('resolvePaces', () {
    final test5k = RaceResult(
      distance: RaceDistance.fiveKm,
      time: const Duration(minutes: 25),
      date: DateTime.utc(2026, 11, 1),
    );
    final race = RaceResult(
      distance: RaceDistance.tenKm,
      time: const Duration(minutes: 50),
      date: DateTime.utc(2026, 12, 1),
    );
    final goal = RunningGoal(
      distance: RaceDistance.marathon,
      targetTime: const Duration(hours: 4),
    );

    test('uses the chosen source', () {
      expect(
        resolvePaces(
          source: PaceSource.latestTest,
          latestTest: test5k,
          latestRace: race,
          goal: goal,
        ),
        test5k.paces,
      );
      expect(
        resolvePaces(
          source: PaceSource.latestRace,
          latestTest: test5k,
          latestRace: race,
          goal: goal,
        ),
        race.paces,
      );
      expect(
        resolvePaces(
          source: PaceSource.goal,
          latestTest: test5k,
          latestRace: race,
          goal: goal,
        ),
        goal.paces,
      );
    });

    test('returns null when the chosen source has no data', () {
      expect(resolvePaces(source: PaceSource.goal, latestTest: test5k), isNull);
      expect(resolvePaces(source: PaceSource.latestRace), isNull);
      expect(resolvePaces(source: PaceSource.latestTest), isNull);
    });
  });

  group('suggestNextGoal', () {
    final goal = RunningGoal(
      distance: RaceDistance.marathon,
      targetTime: const Duration(hours: 4, minutes: 30),
    );
    RaceResult marathon(Duration time) => RaceResult(
      distance: RaceDistance.marathon,
      time: time,
      date: DateTime.utc(2027, 4, 18),
    );

    test('after a reached 4:30 marathon proposes a faster marathon', () {
      final result = marathon(const Duration(hours: 4, minutes: 29));
      final outcome = suggestNextGoal(
        reached: goal,
        result: result,
        latestPain: null,
      );
      expect(outcome, isA<NextGoalSuggested>());
      final suggestion = outcome as NextGoalSuggested;
      expect(suggestion.goal.distance, RaceDistance.marathon);
      expect(
        suggestion.goal.targetTime,
        lessThan(const Duration(hours: 4, minutes: 29)),
      );
      expect(suggestion.basis, result);
      expect(suggestion.timeSaved, greaterThan(Duration.zero));
      expect(suggestion.timeSaved, result.time - suggestion.goal.targetTime);
      // Built on the achieved VDOT plus one step; rounding up the time is
      // the safe direction, so the goal sits between the two.
      expect(suggestion.vdotStep, nextGoalVdotStep);
      expect(suggestion.goal.vdot, greaterThan(result.vdot));
      expect(
        suggestion.goal.vdot,
        lessThanOrEqualTo(result.vdot + nextGoalVdotStep + 1e-9),
      );
    });

    test('rounds the target up to a whole minute for a marathon', () {
      final outcome =
          suggestNextGoal(
                reached: goal,
                result: marathon(
                  const Duration(hours: 4, minutes: 29, seconds: 13),
                ),
                latestPain: null,
              )
              as NextGoalSuggested;
      expect(outcome.goal.targetTime.inSeconds % 60, 0);
    });

    test('rounds the target up to 10 seconds for a 5 km', () {
      final fiveKmGoal = RunningGoal(
        distance: RaceDistance.fiveKm,
        targetTime: const Duration(minutes: 25),
      );
      final outcome =
          suggestNextGoal(
                reached: fiveKmGoal,
                result: RaceResult(
                  distance: RaceDistance.fiveKm,
                  time: const Duration(minutes: 24, seconds: 41),
                  date: DateTime.utc(2027, 1, 1),
                ),
                latestPain: null,
              )
              as NextGoalSuggested;
      expect(outcome.goal.targetTime.inSeconds % 10, 0);
      expect(
        outcome.goal.targetTime,
        lessThan(const Duration(minutes: 24, seconds: 41)),
      );
    });

    test('is always strictly faster than the result', () {
      const times = {
        RaceDistance.fiveKm: Duration(minutes: 25),
        RaceDistance.tenKm: Duration(minutes: 52),
        RaceDistance.halfMarathon: Duration(hours: 2),
        RaceDistance.marathon: Duration(hours: 4, minutes: 20),
      };
      for (final MapEntry(key: distance, value: time) in times.entries) {
        final outcome =
            suggestNextGoal(
                  reached: RunningGoal(distance: distance, targetTime: time),
                  result: RaceResult(
                    distance: distance,
                    time: time,
                    date: DateTime.utc(2027, 1, 1),
                  ),
                  latestPain: null,
                )
                as NextGoalSuggested;
        expect(outcome.goal.targetTime, lessThan(time));
      }
    });

    test('falls back to one step under a fast result', () {
      final fiveKmGoal = RunningGoal(
        distance: RaceDistance.fiveKm,
        targetTime: const Duration(minutes: 13),
      );
      const time = Duration(minutes: 13);
      final outcome =
          suggestNextGoal(
                reached: fiveKmGoal,
                result: RaceResult(
                  distance: RaceDistance.fiveKm,
                  time: time,
                  date: DateTime.utc(2027, 1, 1),
                ),
                latestPain: null,
              )
              as NextGoalSuggested;
      expect(outcome.goal.targetTime, time - RaceDistance.fiveKm.targetStep);
      expect(outcome.timeSaved, RaceDistance.fiveKm.targetStep);
    });

    test('withholds when the goal was not reached', () {
      final outcome = suggestNextGoal(
        reached: goal,
        result: marathon(const Duration(hours: 4, minutes: 40)),
        latestPain: null,
      );
      expect(
        outcome,
        isA<NextGoalWithheld>().having(
          (w) => w.reason,
          'reason',
          NextGoalWithheldReason.goalNotReached,
        ),
      );
    });

    test('withholds when the result is for another distance', () {
      final outcome = suggestNextGoal(
        reached: goal,
        result: RaceResult(
          distance: RaceDistance.halfMarathon,
          time: const Duration(hours: 1, minutes: 50),
          date: DateTime.utc(2027, 4, 18),
        ),
        latestPain: null,
      );
      expect(
        (outcome as NextGoalWithheld).reason,
        NextGoalWithheldReason.goalNotReached,
      );
    });

    test('withholds on an amber or red pain light, whatever the result', () {
      for (final pain in [PainLevel.amber, PainLevel.red]) {
        final outcome = suggestNextGoal(
          reached: goal,
          result: marathon(const Duration(hours: 4, minutes: 20)),
          latestPain: pain,
        );
        expect(
          (outcome as NextGoalWithheld).reason,
          NextGoalWithheldReason.pain,
        );
      }
    });

    test('checks pain before whether the goal was reached', () {
      final outcome = suggestNextGoal(
        reached: goal,
        result: marathon(const Duration(hours: 4, minutes: 40)),
        latestPain: PainLevel.amber,
      );
      expect((outcome as NextGoalWithheld).reason, NextGoalWithheldReason.pain);
    });

    test('still suggests on green and when there is no entry', () {
      for (final pain in [PainLevel.green, null]) {
        final outcome = suggestNextGoal(
          reached: goal,
          result: marathon(const Duration(hours: 4, minutes: 20)),
          latestPain: pain,
        );
        expect(outcome, isA<NextGoalSuggested>());
      }
    });
  });
}
