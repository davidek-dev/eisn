import 'exercise_dose.dart';

/// The id in the exercise library (`assets/exercises/exercises.json`) of
/// what [dose] prescribes.
///
/// The plan engine's [Exercise] enum is coarser than the library: a
/// variant picks a library entry (side plank on the knees is
/// `side_plank_knees`). A dose without a variant, or with a variant the
/// library has no separate entry for (single-leg stand on a cushion), maps
/// to the plain exercise.
String catalogIdOf(ExerciseDose dose) {
  final variant = dose.variant;
  return switch (dose.exercise) {
    Exercise.catCow => 'cat_cow',
    Exercise.worldsGreatestStretch => 'worlds_greatest_stretch',
    Exercise.gluteBridge =>
      variant == ExerciseVariant.singleLeg
          ? 'single_leg_glute_bridge'
          : 'glute_bridge',
    Exercise.plank => 'plank',
    Exercise.sidePlank => switch (variant) {
      ExerciseVariant.kneeling => 'side_plank_knees',
      ExerciseVariant.straightWithHipDips => 'side_plank_hip_dips',
      _ => 'side_plank',
    },
    Exercise.deadBug => 'dead_bug',
    Exercise.calfRaise => switch (variant) {
      ExerciseVariant.singleLeg => 'single_leg_calf_raise',
      ExerciseVariant.singleLegSlowLowering =>
        'single_leg_calf_raise_slow_lowering',
      _ => 'calf_raise',
    },
    Exercise.singleLegStand =>
      variant == ExerciseVariant.eyesClosed
          ? 'single_leg_stand_eyes_closed'
          : 'single_leg_stand',
    Exercise.copenhagenPlank => 'copenhagen_plank_short',
    Exercise.plankShoulderTaps => 'plank_shoulder_taps',
    Exercise.calfStretchWall => 'calf_stretch_wall',
    Exercise.kneelingHipFlexorStretch => 'half_kneeling_hip_flexor_stretch',
  };
}
