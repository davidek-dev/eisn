import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'local_time_zone.dart';

void main() {
  group('RunWalkInterval', () {
    test('sums run and walk time over all repeats', () {
      const interval = RunWalkInterval(
        repeats: 5,
        runSeconds: 90,
        walkSeconds: 120,
      );
      expect(interval.totalSeconds, 1050);
    });
  });

  group('progressions', () {
    test('match the main run table of mk.py', () {
      expect(mainRunProgression, const [
        RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
        RunWalkInterval(repeats: 8, runSeconds: 60, walkSeconds: 120),
        RunWalkInterval(repeats: 8, runSeconds: 90, walkSeconds: 120),
        RunWalkInterval(repeats: 8, runSeconds: 90, walkSeconds: 90),
        RunWalkInterval(repeats: 6, runSeconds: 120, walkSeconds: 120),
        RunWalkInterval(repeats: 7, runSeconds: 120, walkSeconds: 120),
      ]);
    });

    test('match the easy run table of mk.py', () {
      expect(easyRunProgression, const [
        RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120),
        RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120),
        RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
        RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
        RunWalkInterval(repeats: 5, runSeconds: 90, walkSeconds: 120),
        RunWalkInterval(repeats: 6, runSeconds: 90, walkSeconds: 120),
      ]);
    });
  });

  group('RunWalkSession', () {
    test('main run ends with 5 min stretching', () {
      const session = RunWalkSession(
        kind: RunWalkKind.main,
        interval: RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
      );
      expect(session.warmUpWalkMinutes, 5);
      expect(session.coolDownWalkMinutes, 5);
      expect(session.followUp, FollowUpKind.stretching);
      expect(session.followUpMinutes, 5);
      expect(session.followUpExercises, const [
        ExerciseDose(
          exercise: Exercise.calfStretchWall,
          sets: 2,
          holdSeconds: 30,
        ),
        ExerciseDose(
          exercise: Exercise.kneelingHipFlexorStretch,
          sets: 2,
          holdSeconds: 30,
          perSide: true,
        ),
      ]);
    });

    test('easy run ends with 5 min runner strength', () {
      const session = RunWalkSession(
        kind: RunWalkKind.easy,
        interval: RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120),
      );
      expect(session.followUp, FollowUpKind.runnerStrength);
      expect(session.followUpMinutes, 5);
      expect(session.followUpExercises, const [
        ExerciseDose(exercise: Exercise.calfRaise, sets: 2, reps: 15),
        ExerciseDose(exercise: Exercise.gluteBridge, sets: 2, reps: 12),
        ExerciseDose(
          exercise: Exercise.singleLegStand,
          sets: 2,
          holdSeconds: 30,
          perSide: true,
        ),
      ]);
    });

    test('total minutes floor the interval block, as mk.py does', () {
      // 5 x (90 s + 120 s) = 1050 s = 17.5 min, floored to 17.
      // 5 warm-up + 17 + 5 cool-down + 5 follow-up = 32.
      const session = RunWalkSession(
        kind: RunWalkKind.easy,
        interval: RunWalkInterval(repeats: 5, runSeconds: 90, walkSeconds: 120),
      );
      expect(session.totalMinutes, 32);
    });
  });

  group('generateRunWalkPlan', () {
    // Expected days were read off the loop in mk.py for 18.11.-01.12.2026.
    final plan = generateRunWalkPlan(
      start: PlanDate(2026, 11, 18),
      end: PlanDate(2026, 12, 1),
    );

    RunWalkSession run(RunWalkKind kind, int repeats, int run, int walk) =>
        RunWalkSession(
          kind: kind,
          interval: RunWalkInterval(
            repeats: repeats,
            runSeconds: run,
            walkSeconds: walk,
          ),
        );

    test('reproduces the reference plan day by day', () {
      const main = RunWalkKind.main;
      const easy = RunWalkKind.easy;
      expect(plan, [
        RunWalkDay(PlanDate(2026, 11, 18), run(main, 6, 60, 120)),
        RunWalkDay(PlanDate(2026, 11, 19), run(easy, 5, 60, 120)),
        RunWalkDay(PlanDate(2026, 11, 20)),
        RunWalkDay(PlanDate(2026, 11, 21), run(main, 8, 60, 120)),
        RunWalkDay(PlanDate(2026, 11, 22), run(easy, 5, 60, 120)),
        RunWalkDay(PlanDate(2026, 11, 23), run(main, 8, 90, 120)),
        RunWalkDay(PlanDate(2026, 11, 24), run(easy, 6, 60, 120)),
        RunWalkDay(PlanDate(2026, 11, 25), run(main, 8, 90, 90)),
        RunWalkDay(PlanDate(2026, 11, 26), run(easy, 6, 60, 120)),
        RunWalkDay(PlanDate(2026, 11, 27)),
        RunWalkDay(PlanDate(2026, 11, 28), run(main, 6, 120, 120)),
        RunWalkDay(PlanDate(2026, 11, 29), run(easy, 5, 90, 120)),
        RunWalkDay(PlanDate(2026, 11, 30), run(main, 7, 120, 120)),
        RunWalkDay(PlanDate(2026, 12, 1), run(easy, 6, 90, 120)),
      ]);
    });

    test('matches the reference total minutes per day', () {
      final totals = [for (final day in plan) day.session?.totalMinutes];
      expect(totals, [
        33,
        30,
        null,
        39,
        30,
        43,
        33,
        39,
        33,
        null,
        39,
        32,
        43,
        36,
      ]);
    });

    test('Friday is always a rest day and every other day has a run', () {
      for (final day in plan) {
        expect(
          day.isRestDay,
          day.date.weekday == DateTime.friday,
          reason: '${day.date}',
        );
      }
    });

    test('the main/easy toggle does not flip on a rest day', () {
      // Thu 19.11. easy, Fri rest, Sat 21.11. main.
      expect(plan[1].session!.kind, RunWalkKind.easy);
      expect(plan[3].session!.kind, RunWalkKind.main);
    });

    // 00:30 local on Friday 20.11. is still Thursday in UTC east of
    // Greenwich, which used to show Thursday's easy run. Skipped where it
    // cannot bite; CI runs with TZ=Europe/Berlin.
    final fridayAfterMidnight = DateTime(2026, 11, 20, 0, 30);
    test(
      'a UTC now just after local midnight on Friday gives the rest day',
      () {
        final now = fridayAfterMidnight.toUtc();
        expect(now.day, 19, reason: 'precondition: UTC is still Thursday');
        final today = PlanDate.fromLocal(now);
        final day = generateRunWalkPlan(start: today, end: today).single;
        expect(day.date, PlanDate(2026, 11, 20));
        expect(day.isRestDay, isTrue);
      },
      skip: skipUnlessEastOfUtc(fridayAfterMidnight),
    );

    test('a range ending before it starts is empty', () {
      expect(
        generateRunWalkPlan(
          start: PlanDate(2026, 11, 18),
          end: PlanDate(2026, 11, 17),
        ),
        isEmpty,
      );
    });

    test('a single Friday is one rest day', () {
      expect(
        generateRunWalkPlan(
          start: PlanDate(2026, 11, 20),
          end: PlanDate(2026, 11, 20),
        ),
        [RunWalkDay(PlanDate(2026, 11, 20))],
      );
    });

    test('throws when the range needs more runs than the tables hold', () {
      // mk.py raises IndexError here; the tables are not extended.
      expect(
        () => generateRunWalkPlan(
          start: PlanDate(2026, 11, 18),
          end: PlanDate(2026, 12, 2),
        ),
        throwsStateError,
      );
    });

    test('accepts custom progressions', () {
      const one = RunWalkInterval(repeats: 1, runSeconds: 60, walkSeconds: 60);
      final custom = generateRunWalkPlan(
        start: PlanDate(2026, 11, 18),
        end: PlanDate(2026, 11, 19),
        mainProgression: const [one],
        easyProgression: const [one],
      );
      expect(custom.map((d) => d.session!.interval), [one, one]);
    });
    group('with chosen run days', () {
      // Tuesday to Thursday plus the weekend, the owner's choice.
      const days = {
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.saturday,
        DateTime.sunday,
      };

      test('runs only on those weekdays', () {
        final plan = generateRunWalkPlan(
          start: PlanDate(2026, 12, 14),
          end: PlanDate(2026, 12, 20),
          runDays: days,
        );
        expect(plan.map((d) => d.isRestDay), [
          true, // Mon
          false,
          false,
          false,
          true, // Fri
          false,
          false,
        ]);
      });

      test('main and easy alternate over the chosen days', () {
        final plan = generateRunWalkPlan(
          start: PlanDate(2026, 12, 15),
          end: PlanDate(2026, 12, 20),
          runDays: days,
        );
        expect(plan.where((d) => !d.isRestDay).map((d) => d.session!.kind), [
          RunWalkKind.main,
          RunWalkKind.easy,
          RunWalkKind.main,
          RunWalkKind.easy,
          RunWalkKind.main,
        ]);
      });

      test('the default matches the reference: all days but Friday', () {
        expect(referenceRunDays, isNot(contains(DateTime.friday)));
        expect(referenceRunDays, hasLength(6));
      });
    });
  });
}
