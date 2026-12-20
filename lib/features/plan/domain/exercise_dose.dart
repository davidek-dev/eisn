/// Exercises the plan engine prescribes outside of the run itself.
///
/// Names are identifiers, not display text. The UI maps them to localized
/// strings.
enum Exercise {
  catCow,
  worldsGreatestStretch,
  gluteBridge,
  plank,
  sidePlank,
  deadBug,
  calfRaise,
  singleLegStand,
  copenhagenPlank,
  plankShoulderTaps,
  calfStretchWall,
  kneelingHipFlexorStretch,
}

/// How an [Exercise] is performed when the reference names a variant.
enum ExerciseVariant {
  /// Side plank on the knees.
  kneeling,

  /// Side plank with straight legs, on the feet.
  straight,

  /// Side plank with straight legs and 10 hip dips per set.
  straightWithHipDips,

  /// Glute bridge or calf raise on both legs.
  bothLegs,

  /// Glute bridge or calf raise on one leg.
  singleLeg,

  /// Single-leg calf raise, lowering over 3 s.
  singleLegSlowLowering,

  /// Single-leg stand with eyes open.
  eyesOpen,

  /// Single-leg stand with eyes open, on a cushion.
  eyesOpenOnCushion,

  /// Single-leg stand with eyes closed.
  eyesClosed,

  /// Copenhagen plank with the knee on the bench (short lever).
  shortLever,
}

/// One prescribed exercise: how many sets of how many reps or how long a
/// hold. Immutable and compared by value, so plans can be diffed day by day.
final class ExerciseDose {
  const ExerciseDose({
    required this.exercise,
    required this.sets,
    this.variant,
    this.reps,
    this.holdSeconds,
    this.perSide = false,
    this.restSeconds,
  });

  final Exercise exercise;
  final ExerciseVariant? variant;
  final int sets;

  /// Repetitions per set, or null for a pure hold.
  final int? reps;

  /// Hold time per set, or per rep when [reps] is set too.
  final int? holdSeconds;

  /// Whether [reps] or [holdSeconds] count per side or per leg.
  final bool perSide;

  /// Rest between sets, when the reference names one.
  final int? restSeconds;

  /// A copy with [sets] replaced.
  ExerciseDose withSets(int sets) => ExerciseDose(
    exercise: exercise,
    variant: variant,
    sets: sets,
    reps: reps,
    holdSeconds: holdSeconds,
    perSide: perSide,
    restSeconds: restSeconds,
  );

  @override
  bool operator ==(Object other) =>
      other is ExerciseDose &&
      other.exercise == exercise &&
      other.variant == variant &&
      other.sets == sets &&
      other.reps == reps &&
      other.holdSeconds == holdSeconds &&
      other.perSide == perSide &&
      other.restSeconds == restSeconds;

  @override
  int get hashCode => Object.hash(
    exercise,
    variant,
    sets,
    reps,
    holdSeconds,
    perSide,
    restSeconds,
  );

  @override
  String toString() =>
      'ExerciseDose(${exercise.name}'
      '${variant == null ? '' : ' ${variant!.name}'}: $sets x '
      '${reps ?? ''}${reps != null && holdSeconds != null ? ' @ ' : ''}'
      '${holdSeconds == null ? '' : '${holdSeconds}s'}'
      '${perSide ? ' per side' : ''}'
      '${restSeconds == null ? '' : ', rest ${restSeconds}s'})';
}
