import 'package:eisn/features/guided/domain/guided_step.dart';
import 'package:eisn/features/guided/domain/guided_steps.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<GuidedKindShort> kinds(List<GuidedStep> steps) => [
    for (final s in steps) (s.kind, s.isTimed),
  ];

  test('a counted set is one step that ends on done', () {
    final steps = guidedStepsFor(const [
      ExerciseDose(exercise: Exercise.catCow, sets: 1, reps: 10),
    ]);
    expect(steps, hasLength(1));
    expect(steps.single.isTimed, isFalse);
    expect(steps.single.reps, 10);
    expect(steps.single.exercise, Exercise.catCow);
  });

  test('a hold is timed and gets a lead-in', () {
    final steps = guidedStepsFor(const [
      ExerciseDose(exercise: Exercise.plank, sets: 1, holdSeconds: 20),
    ]);
    expect(kinds(steps), [
      (GuidedStepKind.getReady, true),
      (GuidedStepKind.work, true),
    ]);
    expect(steps.first.duration, guidedGetReadyDuration);
    expect(steps.last.duration, const Duration(seconds: 20));
  });

  test('rest follows each set but the last, only where the dose names it', () {
    final withRest = guidedStepsFor(const [
      ExerciseDose(
        exercise: Exercise.plank,
        sets: 3,
        holdSeconds: 30,
        restSeconds: 30,
      ),
    ]);
    expect(kinds(withRest), [
      (GuidedStepKind.getReady, true),
      (GuidedStepKind.work, true),
      (GuidedStepKind.rest, true),
      (GuidedStepKind.work, true),
      (GuidedStepKind.rest, true),
      (GuidedStepKind.work, true),
    ]);
    final noRest = guidedStepsFor(const [
      ExerciseDose(exercise: Exercise.deadBug, sets: 2, reps: 8),
    ]);
    expect(noRest.map((s) => s.kind), [
      GuidedStepKind.work,
      GuidedStepKind.work,
    ]);
  });

  test('a one-sided exercise has a left and a right step per set', () {
    final steps = guidedStepsFor(const [
      ExerciseDose(exercise: Exercise.deadBug, sets: 2, reps: 6, perSide: true),
    ]);
    expect(steps.map((s) => (s.setNumber, s.side)), [
      (1, GuidedSide.left),
      (1, GuidedSide.right),
      (2, GuidedSide.left),
      (2, GuidedSide.right),
    ]);
    expect(steps.every((s) => s.setCount == 2), isTrue);
  });

  test('timed one-sided holds each get a lead-in', () {
    final steps = guidedStepsFor(const [
      ExerciseDose(
        exercise: Exercise.singleLegStand,
        sets: 1,
        holdSeconds: 20,
        perSide: true,
      ),
    ]);
    expect(steps.map((s) => s.kind), [
      GuidedStepKind.getReady,
      GuidedStepKind.work,
      GuidedStepKind.getReady,
      GuidedStepKind.work,
    ]);
  });

  test('a dose with neither reps nor hold is an error', () {
    expect(
      () => guidedStepsFor(const [
        ExerciseDose(exercise: Exercise.catCow, sets: 1),
      ]),
      throwsStateError,
    );
  });

  test('every level of the morning routine expands without error', () {
    for (final week in [-4, -2, 1, 5, 9, 13, 21]) {
      final routine = morningRoutine(week);
      final steps = guidedStepsFor(routine.exercises);
      final sets = routine.exercises.fold<int>(
        0,
        (sum, d) => sum + d.sets * (d.perSide ? 2 : 1),
      );
      expect(
        steps.where((s) => s.isWork),
        hasLength(sets),
        reason: 'week $week',
      );
    }
  });
}

typedef GuidedKindShort = (GuidedStepKind, bool);
