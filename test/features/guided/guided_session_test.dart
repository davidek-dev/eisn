import 'package:eisn/features/guided/domain/guided_plan.dart';
import 'package:eisn/features/guided/domain/guided_session.dart';
import 'package:eisn/features/guided/domain/guided_source.dart';
import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../exercises/test_catalog.dart';

void main() {
  const plank = GuidedExercise(
    catalogId: 'plank',
    sets: 2,
    holdSeconds: 20,
    restSeconds: 30,
  );
  const sidePlank = GuidedExercise(
    catalogId: 'side_plank',
    sets: 1,
    holdSeconds: 15,
    perSide: true,
  );
  Duration s(int seconds) => Duration(seconds: seconds);

  group('plan', () {
    test('sets, sides and pauses in order', () {
      final plan = GuidedPlan(const [plank, sidePlank]);
      expect(
        [for (final p in plan.steps) (p.kind.name, p.duration.inSeconds)],
        [
          ('ready', 10),
          ('work', 20),
          ('rest', 30),
          ('work', 20),
          ('rest', 15),
          ('work', 15),
          ('switchSides', 5),
          ('work', 15),
        ],
      );
      expect(plan.steps[5].side, GuidedSide.left);
      expect(plan.steps[7].side, GuidedSide.right);
      expect(plan.total, s(130));
    });

    test('repetitions are paced, with the hold on top', () {
      expect(
        const GuidedExercise(
          catalogId: 'glute_bridge',
          sets: 1,
          reps: 12,
          holdSeconds: 2,
        ).workTime,
        s(60),
      );
      // Alternates: 8 per side are 16 repetitions in one step.
      const deadBug = GuidedExercise(
        catalogId: 'dead_bug',
        sets: 1,
        reps: 8,
        perSide: true,
      );
      expect(deadBug.splitsSides, isFalse);
      expect(deadBug.workTime, s(48));
    });

    test('every dose of the plan and the library becomes a training', () {
      for (var week = -4; week <= 29; week++) {
        if (week == 0) continue;
        final plan = GuidedPlan([
          ...morningRoutine(week).exercises.map(GuidedExercise.fromDose),
        ]);
        // The plan calls it 15 minutes; with pauses it stays in the range
        // of a short session.
        expect(plan.total, lessThan(const Duration(minutes: 30)));
        for (final e in plan.exercises) {
          expect(testCatalog.byId(e.catalogId), isNotNull);
        }
      }
      GuidedPlan([...runnerStrengthExercises.map(GuidedExercise.fromDose)]);
      for (final exercise in testCatalog.all) {
        final plan = GuidedPlan([GuidedExercise.fromLibrary(exercise)]);
        expect(plan.steps.last.isWork, isTrue);
      }
    });

    test('needs an exercise', () {
      expect(() => GuidedPlan(const []), throwsArgumentError);
    });
  });

  group('session', () {
    final plan = GuidedPlan(const [plank, sidePlank]);

    test('runs through by itself and counts everything', () {
      var session = GuidedSession(plan).start();
      session = session.advance(s(15));
      expect(session.index, 1);
      expect(session.inStep, s(5));
      expect(session.remaining, s(15));

      session = session.advance(s(200));
      expect(session.isFinished, isTrue);
      expect(session.active, plan.total);
      expect(session.completedExercises, {0, 1});
    });

    test('stands still while paused', () {
      final session = GuidedSession(plan).start().advance(s(5)).pause();
      expect(session.advance(s(60)).inStep, s(5));
    });

    test('skipping counts a step from a third of its time on', () {
      // Ready, then the first plank for 7 of 20 s, then its rest.
      var session = GuidedSession(plan).start().next().advance(s(7)).next();
      expect(session.doneSteps, {1});
      // The second set is skipped at once: the exercise is not done.
      session = session.next().next();
      expect(session.step.exercise, 1);
      expect(session.completedExercises, isEmpty);
    });

    test('back restarts a step, or goes to the one before', () {
      var session = GuidedSession(plan).start().advance(s(20));
      expect(session.inStep, s(10));
      session = session.back();
      expect((session.index, session.inStep), (1, Duration.zero));
      // From the rest back to the set before.
      session = session.advance(s(25)).back();
      expect(session.index, 1);
      expect(session.back().index, 0);
      expect(session.back().back().index, 0);
    });

    test('finishing early keeps what is done', () {
      final session = GuidedSession(plan).start().advance(s(81)).finish();
      expect(session.isFinished, isTrue);
      expect(session.completedExercises, {0});
    });
  });

  test('a source survives its route', () {
    for (final source in [
      GuidedSource.routine,
      GuidedSource.followUp,
      GuidedSource.strength,
      const GuidedSource.exercise('plank'),
    ]) {
      expect(GuidedSource.fromKey(source.key), source);
    }
  });
}
