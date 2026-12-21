import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:eisn/features/plan/presentation/exercise_labels.dart';
import 'package:eisn/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('every exercise and variant has a name', () {
    for (final e in Exercise.values) {
      expect(l10n.exerciseName(e), isNotEmpty, reason: '$e');
    }
    for (final v in ExerciseVariant.values) {
      expect(l10n.variantName(v), isNotEmpty, reason: '$v');
    }
  });

  test('every dose of the plan can be written', () {
    final doses = [
      for (final level in morningRoutineLevels.values) ...level,
      ...morningRoutine(1).exercises,
      ...const RunWalkSession(
        kind: RunWalkKind.main,
        interval: RunWalkInterval(repeats: 1, runSeconds: 1, walkSeconds: 1),
      ).followUpExercises,
      ...const RunWalkSession(
        kind: RunWalkKind.easy,
        interval: RunWalkInterval(repeats: 1, runSeconds: 1, walkSeconds: 1),
      ).followUpExercises,
    ];
    for (final dose in doses) {
      expect(l10n.doseText(dose), isNotEmpty, reason: '$dose');
      expect(l10n.exerciseTitle(dose), isNotEmpty, reason: '$dose');
    }
  });

  test('writes reps, holds and sides', () {
    expect(
      l10n.doseText(
        const ExerciseDose(exercise: Exercise.catCow, sets: 1, reps: 10),
      ),
      '1 x 10',
    );
    expect(
      l10n.doseText(
        const ExerciseDose(exercise: Exercise.plank, sets: 3, holdSeconds: 40),
      ),
      '3 x 40 s',
    );
    expect(
      l10n.doseText(
        const ExerciseDose(
          exercise: Exercise.deadBug,
          sets: 2,
          reps: 8,
          perSide: true,
        ),
      ),
      '2 x 8 per side',
    );
    expect(
      l10n.doseText(
        const ExerciseDose(
          exercise: Exercise.worldsGreatestStretch,
          sets: 1,
          reps: 5,
          holdSeconds: 2,
          perSide: true,
        ),
      ),
      '1 x 5 per side, hold 2 s',
    );
  });

  test('puts the variant after the name', () {
    expect(
      l10n.exerciseTitle(
        const ExerciseDose(
          exercise: Exercise.sidePlank,
          variant: ExerciseVariant.kneeling,
          sets: 2,
          holdSeconds: 15,
        ),
      ),
      'side plank, on the knees',
    );
  });
}
