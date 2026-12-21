import '../../../l10n/app_localizations.dart';
import '../../plan/domain/exercise_dose.dart';
import '../../plan/domain/run_walk_plan.dart';
import '../../plan/presentation/exercise_labels.dart';
import '../domain/guided_step.dart';
import '../domain/guided_target.dart';

/// Localized texts of the guided mode. The domain only knows identifiers.
extension GuidedLabels on AppLocalizations {
  String guidedTargetTitle(GuidedTarget target, {FollowUpKind? followUp}) =>
      switch (target) {
        GuidedTarget.morningRoutine => guidedTitleRoutine,
        GuidedTarget.strength =>
          followUp == FollowUpKind.stretching
              ? guidedTitleStretching
              : guidedTitleStrength,
      };

  String guidedKind(GuidedStepKind kind) => switch (kind) {
    GuidedStepKind.getReady => guidedKindGetReady,
    GuidedStepKind.work => guidedKindWork,
    GuidedStepKind.rest => guidedKindRest,
  };

  /// The headline of a step: the exercise, or what the pause is for.
  String guidedStepTitle(GuidedStep step, {GuidedStep? following}) {
    final exercise = step.exercise;
    if (exercise != null) {
      return exerciseTitle(
        ExerciseDose(
          exercise: exercise,
          variant: step.variant,
          sets: 1,
          reps: 1,
        ),
      );
    }
    // A lead-in names the exercise it prepares.
    final next = following;
    if (step.kind == GuidedStepKind.getReady && next?.exercise != null) {
      return guidedStepTitle(next!);
    }
    return guidedKind(step.kind);
  }

  /// Set and side of a work step, for example `set 2 of 3, left side`.
  String? guidedStepDetail(GuidedStep step) {
    if (!step.isWork) return null;
    return [
      if (step.setCount > 1) guidedSetOf(step.setNumber, step.setCount),
      if (step.side case final side?)
        side == GuidedSide.left ? guidedSideLeft : guidedSideRight,
    ].join(', ');
  }

  String guidedRepsText(GuidedStep step) {
    final hold = step.holdSeconds;
    return hold == null
        ? guidedReps(step.reps!)
        : guidedRepsHold(step.reps!, hold);
  }

  /// What comes after [step]: the next exercise, a rest or the end.
  String guidedNextText(GuidedStep? step, GuidedStep? afterThat) {
    if (step == null) return guidedNextEnd;
    return switch (step.kind) {
      GuidedStepKind.rest => guidedNextRest,
      GuidedStepKind.getReady => guidedNext(
        guidedStepTitle(step, following: afterThat),
      ),
      GuidedStepKind.work => guidedNext(guidedStepTitle(step)),
    };
  }
}
