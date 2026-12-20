/// Morning routine (mobility and core), levels 1 to 7.
///
/// Ported from `MR_LEVELS`, `mr_level` and `morgenroutine` in
/// `tool/reference/plan_generator/sessions.py`. The doses are the
/// reference's numbers; do not tune them here. The exercise types are
/// supported by published guidance, the level table itself is not, see
/// `docs/sources/morning-routine.md`. The reference schedules the routine
/// on two days a week (`gen.py`), not daily.
library;

import 'exercise_dose.dart';
import 'plan_week.dart';

/// Minutes of the routine itself, without the optional walk.
const int morningRoutineBaseMinutes = 15;

const _catCow = ExerciseDose(exercise: Exercise.catCow, sets: 1, reps: 10);
const _worldsGreatestStretch = ExerciseDose(
  exercise: Exercise.worldsGreatestStretch,
  sets: 1,
  reps: 5,
  holdSeconds: 2,
  perSide: true,
);

/// The level-specific exercises of each level, in routine order, before
/// any deload reduction. Cat-cow and world's greatest stretch open every
/// level and are not listed here.
const Map<int, List<ExerciseDose>> morningRoutineLevels = {
  1: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.bothLegs,
      sets: 2,
      reps: 12,
      holdSeconds: 2,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 2,
      holdSeconds: 20,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.kneeling,
      sets: 2,
      holdSeconds: 15,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 2, reps: 6, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.bothLegs,
      sets: 2,
      reps: 12,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesOpen,
      sets: 2,
      holdSeconds: 20,
      perSide: true,
    ),
  ],
  2: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.bothLegs,
      sets: 2,
      reps: 15,
      holdSeconds: 2,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 2,
      holdSeconds: 30,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.kneeling,
      sets: 2,
      holdSeconds: 20,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 2, reps: 8, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.bothLegs,
      sets: 2,
      reps: 15,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesOpen,
      sets: 2,
      holdSeconds: 30,
      perSide: true,
    ),
  ],
  3: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.singleLeg,
      sets: 2,
      reps: 8,
      holdSeconds: 2,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 3,
      holdSeconds: 30,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.straight,
      sets: 2,
      holdSeconds: 20,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 3, reps: 8, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.singleLeg,
      sets: 2,
      reps: 10,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesOpenOnCushion,
      sets: 2,
      holdSeconds: 30,
      perSide: true,
    ),
  ],
  4: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.singleLeg,
      sets: 2,
      reps: 10,
      holdSeconds: 2,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 3,
      holdSeconds: 40,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.straight,
      sets: 3,
      holdSeconds: 25,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 3, reps: 10, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.singleLeg,
      sets: 2,
      reps: 12,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesClosed,
      sets: 2,
      holdSeconds: 20,
      perSide: true,
    ),
  ],
  5: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.singleLeg,
      sets: 3,
      reps: 10,
      holdSeconds: 2,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 3,
      holdSeconds: 50,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.straight,
      sets: 3,
      holdSeconds: 30,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 3, reps: 10, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.singleLegSlowLowering,
      sets: 3,
      reps: 12,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesClosed,
      sets: 2,
      holdSeconds: 30,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.copenhagenPlank,
      variant: ExerciseVariant.shortLever,
      sets: 2,
      holdSeconds: 15,
      perSide: true,
    ),
  ],
  6: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.singleLeg,
      sets: 3,
      reps: 12,
      holdSeconds: 2,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 3,
      holdSeconds: 60,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.straight,
      sets: 3,
      holdSeconds: 35,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 3, reps: 12, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.singleLegSlowLowering,
      sets: 3,
      reps: 15,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesClosed,
      sets: 2,
      holdSeconds: 30,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.copenhagenPlank,
      variant: ExerciseVariant.shortLever,
      sets: 2,
      holdSeconds: 20,
      perSide: true,
    ),
  ],
  7: [
    ExerciseDose(
      exercise: Exercise.gluteBridge,
      variant: ExerciseVariant.singleLeg,
      sets: 3,
      reps: 12,
      holdSeconds: 2,
      perSide: true,
      restSeconds: 30,
    ),
    // Two sets, fewer than level 6. This is the reference value.
    ExerciseDose(
      exercise: Exercise.plank,
      sets: 2,
      holdSeconds: 60,
      restSeconds: 30,
    ),
    ExerciseDose(
      exercise: Exercise.sidePlank,
      variant: ExerciseVariant.straightWithHipDips,
      sets: 3,
      holdSeconds: 40,
      perSide: true,
      restSeconds: 30,
    ),
    ExerciseDose(exercise: Exercise.deadBug, sets: 3, reps: 12, perSide: true),
    ExerciseDose(
      exercise: Exercise.calfRaise,
      variant: ExerciseVariant.singleLegSlowLowering,
      sets: 3,
      reps: 15,
      perSide: true,
    ),
    ExerciseDose(
      exercise: Exercise.singleLegStand,
      variant: ExerciseVariant.eyesClosed,
      sets: 2,
      holdSeconds: 30,
      perSide: true,
    ),
    ExerciseDose(exercise: Exercise.plankShoulderTaps, sets: 2, reps: 20),
  ],
};

/// Routine level for plan [week].
///
/// Mirrors `mr_level` in `sessions.py`, including its fallback to level 5
/// for every week outside the bands (week 0, 28, 29 and beyond).
int morningRoutineLevelFor(int week) {
  if (week == -4 || week == -3) return 1;
  if (week == -2 || week == -1) return 2;
  if (week >= 1 && week <= 4) return 3;
  if (week >= 5 && week <= 8) return 4;
  if (week >= 9 && week <= 12) return 5;
  if (week >= 13 && week <= 20) return 6;
  if (week >= 21 && week <= 27) return 7;
  return 5;
}

/// The morning routine for plan [week], optionally followed by a brisk
/// walk of [walkMinutes].
///
/// In reduced weeks ([isReducedWeek]) every exercise of the level loses
/// one set, down to at least one. The single-leg stand keeps its sets, as
/// in the reference. Throws [ArgumentError] for a negative [walkMinutes].
MorningRoutine morningRoutine(int week, {int walkMinutes = 0}) {
  if (walkMinutes < 0) {
    throw ArgumentError.value(walkMinutes, 'walkMinutes', 'must be >= 0');
  }
  final level = morningRoutineLevelFor(week);
  final reduced = isReducedWeek(week);
  final reduction = reduced ? 1 : 0;
  final exercises = [
    _catCow,
    _worldsGreatestStretch,
    for (final dose in morningRoutineLevels[level]!)
      dose.exercise == Exercise.singleLegStand
          ? dose
          : dose.withSets(_atLeastOne(dose.sets - reduction)),
  ];
  return MorningRoutine(
    week: week,
    level: level,
    isReduced: reduced,
    exercises: List.unmodifiable(exercises),
    walkMinutes: walkMinutes,
  );
}

int _atLeastOne(int sets) => sets < 1 ? 1 : sets;

bool _sameDoses(List<ExerciseDose> a, List<ExerciseDose> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One morning routine session. Immutable and compared by value.
final class MorningRoutine {
  const MorningRoutine({
    required this.week,
    required this.level,
    required this.isReduced,
    required this.exercises,
    this.walkMinutes = 0,
  });

  final int week;
  final int level;
  final bool isReduced;
  final List<ExerciseDose> exercises;

  /// Brisk walk right after the routine, 0 for none.
  final int walkMinutes;

  int get totalMinutes => morningRoutineBaseMinutes + walkMinutes;

  @override
  bool operator ==(Object other) =>
      other is MorningRoutine &&
      other.week == week &&
      other.level == level &&
      other.isReduced == isReduced &&
      other.walkMinutes == walkMinutes &&
      _sameDoses(other.exercises, exercises);

  @override
  int get hashCode => Object.hash(
    week,
    level,
    isReduced,
    walkMinutes,
    Object.hashAll(exercises),
  );
}
