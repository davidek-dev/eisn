import '../../plan/domain/exercise_dose.dart';
import 'guided_step.dart';

/// Length of the lead-in before a timed exercise.
///
/// A pacing choice of the guided mode, not a training rule: without it a
/// hold would start the moment the step before it ends. No source; the
/// doses themselves are untouched.
const Duration guidedGetReadyDuration = Duration(seconds: 5);

/// Expands the prescribed [doses] into the steps of a guided session.
///
/// Every set is one work step; a one-sided exercise has a left and a right
/// step per set. A dose with [ExerciseDose.reps] is a counted set that ends
/// when the user taps done (the reps get no invented tempo); a pure hold
/// runs against the clock. A rest step follows each set but the last of an
/// exercise, and only where the dose names [ExerciseDose.restSeconds].
/// Every timed work step that does not follow a rest or lead-in gets a
/// [guidedGetReadyDuration] lead-in.
///
/// Throws [StateError] for a dose with neither reps nor a hold.
List<GuidedStep> guidedStepsFor(List<ExerciseDose> doses) {
  final steps = <GuidedStep>[];
  for (final dose in doses) {
    final reps = dose.reps;
    final hold = dose.holdSeconds;
    if (reps == null && hold == null) {
      throw StateError('${dose.exercise.name} has neither reps nor a hold');
    }
    for (var set = 1; set <= dose.sets; set++) {
      for (final side
          in dose.perSide
              ? const [GuidedSide.left, GuidedSide.right]
              : const [null]) {
        final work = GuidedStep(
          kind: GuidedStepKind.work,
          exercise: dose.exercise,
          variant: dose.variant,
          setNumber: set,
          setCount: dose.sets,
          side: side,
          reps: reps,
          holdSeconds: hold,
          duration: reps == null ? Duration(seconds: hold!) : null,
        );
        if (work.isTimed && !_resting(steps)) {
          steps.add(
            const GuidedStep(
              kind: GuidedStepKind.getReady,
              duration: guidedGetReadyDuration,
            ),
          );
        }
        steps.add(work);
      }
      final rest = dose.restSeconds;
      if (rest != null && rest > 0 && set < dose.sets) {
        steps.add(
          GuidedStep(
            kind: GuidedStepKind.rest,
            duration: Duration(seconds: rest),
          ),
        );
      }
    }
  }
  return List.unmodifiable(steps);
}

bool _resting(List<GuidedStep> steps) => steps.isNotEmpty && !steps.last.isWork;
