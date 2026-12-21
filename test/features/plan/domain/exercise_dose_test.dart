import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const dose = ExerciseDose(
    exercise: Exercise.sidePlank,
    variant: ExerciseVariant.straight,
    sets: 3,
    holdSeconds: 30,
    perSide: true,
    restSeconds: 30,
  );

  group('ExerciseDose', () {
    test('compares by value', () {
      const same = ExerciseDose(
        exercise: Exercise.sidePlank,
        variant: ExerciseVariant.straight,
        sets: 3,
        holdSeconds: 30,
        perSide: true,
        restSeconds: 30,
      );
      expect(same, dose);
      expect(same.hashCode, dose.hashCode);
      expect(dose, isNot(dose.withSets(2)));
    });

    test('withSets changes only the sets', () {
      final fewer = dose.withSets(2);
      expect(fewer.sets, 2);
      expect(fewer.exercise, dose.exercise);
      expect(fewer.variant, dose.variant);
      expect(fewer.holdSeconds, dose.holdSeconds);
      expect(fewer.perSide, dose.perSide);
      expect(fewer.restSeconds, dose.restSeconds);
      expect(fewer.withSets(3), dose);
    });

    test('prints a readable summary for test diffs', () {
      expect(
        dose.toString(),
        'ExerciseDose(sidePlank straight: 3 x 30s per side, rest 30s)',
      );
    });
  });
}
