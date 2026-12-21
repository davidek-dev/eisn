import '../../../l10n/app_localizations.dart';
import '../domain/exercise_dose.dart';

/// Localized texts for the exercises of the plan engine. The domain only
/// knows identifiers, see [Exercise].
extension ExerciseLabels on AppLocalizations {
  String exerciseName(Exercise exercise) => switch (exercise) {
    Exercise.catCow => planExerciseCatCow,
    Exercise.worldsGreatestStretch => planExerciseWorldsGreatestStretch,
    Exercise.gluteBridge => planExerciseGluteBridge,
    Exercise.plank => planExercisePlank,
    Exercise.sidePlank => planExerciseSidePlank,
    Exercise.deadBug => planExerciseDeadBug,
    Exercise.calfRaise => planExerciseCalfRaise,
    Exercise.singleLegStand => planExerciseSingleLegStand,
    Exercise.copenhagenPlank => planExerciseCopenhagenPlank,
    Exercise.plankShoulderTaps => planExercisePlankShoulderTaps,
    Exercise.calfStretchWall => planExerciseCalfStretchWall,
    Exercise.kneelingHipFlexorStretch => planExerciseKneelingHipFlexorStretch,
  };

  String variantName(ExerciseVariant variant) => switch (variant) {
    ExerciseVariant.kneeling => planVariantKneeling,
    ExerciseVariant.straight => planVariantStraight,
    ExerciseVariant.straightWithHipDips => planVariantStraightWithHipDips,
    ExerciseVariant.bothLegs => planVariantBothLegs,
    ExerciseVariant.singleLeg => planVariantSingleLeg,
    ExerciseVariant.singleLegSlowLowering => planVariantSingleLegSlowLowering,
    ExerciseVariant.eyesOpen => planVariantEyesOpen,
    ExerciseVariant.eyesOpenOnCushion => planVariantEyesOpenOnCushion,
    ExerciseVariant.eyesClosed => planVariantEyesClosed,
    ExerciseVariant.shortLever => planVariantShortLever,
  };

  /// The exercise name, followed by its variant when it has one.
  String exerciseTitle(ExerciseDose dose) {
    final name = exerciseName(dose.exercise);
    final variant = dose.variant;
    return variant == null
        ? name
        : planExerciseWithVariant(name, variantName(variant));
  }

  /// Sets with repetitions or hold time, for example `2 x 12 per side`.
  /// Rest between sets is not shown.
  String doseText(ExerciseDose dose) {
    final reps = dose.reps;
    final hold = dose.holdSeconds;
    final perSide = dose.perSide;
    if (reps != null && hold != null) {
      return perSide
          ? planDoseRepsHoldPerSide(dose.sets, reps, hold)
          : planDoseRepsHold(dose.sets, reps, hold);
    }
    if (reps != null) {
      return perSide
          ? planDoseRepsPerSide(dose.sets, reps)
          : planDoseReps(dose.sets, reps);
    }
    if (hold != null) {
      return perSide
          ? planDoseHoldPerSide(dose.sets, hold)
          : planDoseHold(dose.sets, hold);
    }
    throw StateError('${dose.exercise.name} has neither reps nor a hold');
  }
}
