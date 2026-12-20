import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:flutter_test/flutter_test.dart';

// Expected values were read off sessions.py (`morgenroutine`) for the
// same weeks.

const _catCow = ExerciseDose(exercise: Exercise.catCow, sets: 1, reps: 10);
const _worldsGreatest = ExerciseDose(
  exercise: Exercise.worldsGreatestStretch,
  sets: 1,
  reps: 5,
  holdSeconds: 2,
  perSide: true,
);

ExerciseDose _bridge(ExerciseVariant v, int sets, int reps) => ExerciseDose(
  exercise: Exercise.gluteBridge,
  variant: v,
  sets: sets,
  reps: reps,
  holdSeconds: 2,
  perSide: v == ExerciseVariant.singleLeg,
  restSeconds: 30,
);

ExerciseDose _plank(int sets, int seconds) => ExerciseDose(
  exercise: Exercise.plank,
  sets: sets,
  holdSeconds: seconds,
  restSeconds: 30,
);

ExerciseDose _side(ExerciseVariant v, int sets, int seconds) => ExerciseDose(
  exercise: Exercise.sidePlank,
  variant: v,
  sets: sets,
  holdSeconds: seconds,
  perSide: true,
  restSeconds: 30,
);

ExerciseDose _deadBug(int sets, int reps) => ExerciseDose(
  exercise: Exercise.deadBug,
  sets: sets,
  reps: reps,
  perSide: true,
);

ExerciseDose _calf(ExerciseVariant v, int sets, int reps) => ExerciseDose(
  exercise: Exercise.calfRaise,
  variant: v,
  sets: sets,
  reps: reps,
  perSide: v != ExerciseVariant.bothLegs,
);

ExerciseDose _balance(ExerciseVariant v, int sets, int seconds) => ExerciseDose(
  exercise: Exercise.singleLegStand,
  variant: v,
  sets: sets,
  holdSeconds: seconds,
  perSide: true,
);

void main() {
  group('morningRoutineLevelFor', () {
    test('follows the week bands of the reference', () {
      const expected = {
        -4: 1,
        -3: 1,
        -2: 2,
        -1: 2,
        1: 3,
        4: 3,
        5: 4,
        8: 4,
        9: 5,
        12: 5,
        13: 6,
        20: 6,
        21: 7,
        27: 7,
      };
      expected.forEach((week, level) {
        expect(morningRoutineLevelFor(week), level, reason: 'week $week');
      });
    });

    test('falls back to level 5 outside the bands, as the reference does', () {
      for (final week in [0, 28, 29, 40, -5]) {
        expect(morningRoutineLevelFor(week), 5, reason: 'week $week');
      }
    });
  });

  group('morningRoutineLevels', () {
    test('defines exactly levels 1 to 7', () {
      expect(morningRoutineLevels.keys, [1, 2, 3, 4, 5, 6, 7]);
    });
  });

  group('morningRoutine', () {
    test('week -4: level 1, full volume, 15 min', () {
      final routine = morningRoutine(-4);
      expect(routine.week, -4);
      expect(routine.level, 1);
      expect(routine.isReduced, isFalse);
      expect(routine.walkMinutes, 0);
      expect(routine.totalMinutes, 15);
      expect(routine.exercises, [
        _catCow,
        _worldsGreatest,
        _bridge(ExerciseVariant.bothLegs, 2, 12),
        _plank(2, 20),
        _side(ExerciseVariant.kneeling, 2, 15),
        _deadBug(2, 6),
        _calf(ExerciseVariant.bothLegs, 2, 12),
        _balance(ExerciseVariant.eyesOpen, 2, 20),
      ]);
    });

    test('week 1 with a 20 min walk: level 3, 35 min', () {
      final routine = morningRoutine(1, walkMinutes: 20);
      expect(routine.level, 3);
      expect(routine.walkMinutes, 20);
      expect(routine.totalMinutes, 35);
      expect(routine.exercises, [
        _catCow,
        _worldsGreatest,
        _bridge(ExerciseVariant.singleLeg, 2, 8),
        _plank(3, 30),
        _side(ExerciseVariant.straight, 2, 20),
        _deadBug(3, 8),
        _calf(ExerciseVariant.singleLeg, 2, 10),
        _balance(ExerciseVariant.eyesOpenOnCushion, 2, 30),
      ]);
    });

    test('deload week 4 drops one set per exercise, never balance', () {
      final routine = morningRoutine(4);
      expect(routine.level, 3);
      expect(routine.isReduced, isTrue);
      expect(routine.totalMinutes, 15);
      expect(routine.exercises, [
        _catCow,
        _worldsGreatest,
        _bridge(ExerciseVariant.singleLeg, 1, 8),
        _plank(2, 30),
        _side(ExerciseVariant.straight, 1, 20),
        _deadBug(2, 8),
        _calf(ExerciseVariant.singleLeg, 1, 10),
        _balance(ExerciseVariant.eyesOpenOnCushion, 2, 30),
      ]);
    });

    test('reduction keeps at least one set', () {
      final routine = morningRoutine(4);
      for (final dose in routine.exercises) {
        expect(dose.sets, greaterThanOrEqualTo(1));
      }
    });

    test('week 9: level 5 adds the short Copenhagen plank', () {
      final routine = morningRoutine(9);
      expect(routine.level, 5);
      expect(routine.exercises, [
        _catCow,
        _worldsGreatest,
        _bridge(ExerciseVariant.singleLeg, 3, 10),
        _plank(3, 50),
        _side(ExerciseVariant.straight, 3, 30),
        _deadBug(3, 10),
        _calf(ExerciseVariant.singleLegSlowLowering, 3, 12),
        _balance(ExerciseVariant.eyesClosed, 2, 30),
        const ExerciseDose(
          exercise: Exercise.copenhagenPlank,
          variant: ExerciseVariant.shortLever,
          sets: 2,
          holdSeconds: 15,
          perSide: true,
        ),
      ]);
    });

    test('deload week 12 also reduces the extra exercise', () {
      final routine = morningRoutine(12);
      expect(routine.exercises.last.exercise, Exercise.copenhagenPlank);
      expect(routine.exercises.last.sets, 1);
    });

    test('week 13: level 6 Copenhagen plank holds 20 s', () {
      final routine = morningRoutine(13);
      expect(routine.level, 6);
      expect(routine.exercises[3], _plank(3, 60));
      expect(
        routine.exercises.last,
        const ExerciseDose(
          exercise: Exercise.copenhagenPlank,
          variant: ExerciseVariant.shortLever,
          sets: 2,
          holdSeconds: 20,
          perSide: true,
        ),
      );
    });

    test('week 21: level 7 has fewer plank sets and shoulder taps', () {
      final routine = morningRoutine(21);
      expect(routine.level, 7);
      expect(routine.exercises, [
        _catCow,
        _worldsGreatest,
        _bridge(ExerciseVariant.singleLeg, 3, 12),
        _plank(2, 60),
        _side(ExerciseVariant.straightWithHipDips, 3, 40),
        _deadBug(3, 12),
        _calf(ExerciseVariant.singleLegSlowLowering, 3, 15),
        _balance(ExerciseVariant.eyesClosed, 2, 30),
        const ExerciseDose(
          exercise: Exercise.plankShoulderTaps,
          sets: 2,
          reps: 20,
        ),
      ]);
    });

    test('week 28 (taper) uses level 5 and is reduced', () {
      final routine = morningRoutine(28);
      expect(routine.level, 5);
      expect(routine.isReduced, isTrue);
      expect(routine.exercises[3], _plank(2, 50));
      expect(routine.exercises.last.sets, 1);
    });

    test('rejects a negative walk', () {
      expect(() => morningRoutine(1, walkMinutes: -1), throwsArgumentError);
    });

    test('compares by value', () {
      expect(morningRoutine(5), morningRoutine(5));
      expect(morningRoutine(5).hashCode, morningRoutine(5).hashCode);
      expect(morningRoutine(5), isNot(morningRoutine(5, walkMinutes: 10)));
    });
  });
}
