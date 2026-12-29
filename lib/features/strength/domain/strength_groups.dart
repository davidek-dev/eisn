import '../../plan/domain/exercise_dose.dart';
import '../../plan/domain/morning_routine.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/plan_week.dart';

/// The four groups of the strength section.
enum StrengthGroup {
  core,
  legs,
  move,
  balance;

  static StrengthGroup of(Exercise exercise) => switch (exercise) {
    Exercise.plank ||
    Exercise.sidePlank ||
    Exercise.deadBug ||
    Exercise.copenhagenPlank ||
    Exercise.plankShoulderTaps => core,
    Exercise.gluteBridge || Exercise.calfRaise => legs,
    Exercise.catCow ||
    Exercise.worldsGreatestStretch ||
    Exercise.calfStretchWall ||
    Exercise.kneelingHipFlexorStretch => move,
    Exercise.singleLegStand => balance,
  };
}

/// Seconds one repetition takes, the lifting speed of the guided training
/// (`docs/sources/guided-training.md`).
const int secondsPerRep = 3;

/// About how long [dose] takes without rests.
int doseSeconds(ExerciseDose dose) {
  final once = dose.reps == null
      ? dose.holdSeconds ?? 0
      : dose.reps! * (dose.holdSeconds ?? secondsPerRep);
  return dose.sets * once * (dose.perSide ? 2 : 1);
}

/// Seconds per group from the exercises ticked on each day. The dose of a
/// day is the one the plan had in that week.
Map<StrengthGroup, int> groupSeconds(
  Map<PlanDate, Set<Exercise>> checked, {
  required PlanDate week1Monday,
}) {
  final result = {for (final g in StrengthGroup.values) g: 0};
  for (final MapEntry(key: day, value: exercises) in checked.entries) {
    final routine = morningRoutine(
      planWeekIndex(day, week1Monday: week1Monday),
    );
    for (final dose in routine.exercises) {
      if (!exercises.contains(dose.exercise)) continue;
      final group = StrengthGroup.of(dose.exercise);
      result[group] = result[group]! + doseSeconds(dose);
    }
  }
  return result;
}

/// How the exercises of [group] grow in the plan: for each exercise of the
/// week of [today], its dose in that and the [back] weeks before.
List<({ExerciseDose dose, List<int> amounts})> groupProgress(
  StrengthGroup group,
  PlanDate today, {
  required PlanDate week1Monday,
  int back = 6,
}) {
  MorningRoutine at(int weeks) => morningRoutine(
    planWeekIndex(today.addDays(-7 * weeks), week1Monday: week1Monday),
  );
  int amount(ExerciseDose dose) => dose.reps ?? dose.holdSeconds ?? 0;
  return [
    for (final dose in at(0).exercises)
      if (StrengthGroup.of(dose.exercise) == group)
        (
          dose: dose,
          amounts: [
            for (var w = back; w >= 0; w--)
              at(w).exercises
                  .where((d) => d.exercise == dose.exercise)
                  .map(amount)
                  .firstOrNull ??
                  0,
          ],
        ),
  ];
}
