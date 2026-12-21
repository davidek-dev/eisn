import 'package:eisn/features/exercises/domain/exercise.dart';
import 'package:flutter_test/flutter_test.dart';

Exercise _exercise(String id, {ExerciseCategory? category}) => Exercise(
  id: id,
  name: 'Exercise $id',
  category: category ?? ExerciseCategory.core,
  target: 'core',
  cues: const ['Breathe calmly.'],
  dosage: RepsDosage(sets: 2, reps: 10),
);

void main() {
  group('ExerciseCategory.parse', () {
    test('reads every name back', () {
      for (final category in ExerciseCategory.values) {
        expect(ExerciseCategory.parse(category.name), category);
      }
    });

    test('rejects unknown names', () {
      expect(() => ExerciseCategory.parse('cardio'), throwsArgumentError);
    });
  });

  group('Exercise', () {
    test('advancedDose is off unless set', () {
      expect(_exercise('plank').advancedDose, isFalse);
    });
  });

  group('Dosage', () {
    test('reps dosage requires positive sets and reps', () {
      expect(() => RepsDosage(sets: 0, reps: 10), throwsArgumentError);
      expect(() => RepsDosage(sets: 2, reps: 0), throwsArgumentError);
      expect(RepsDosage(sets: 2, reps: 10).perSide, isFalse);
    });

    test('hold dosage requires positive sets and seconds', () {
      expect(() => HoldDosage(sets: 0, seconds: 20), throwsArgumentError);
      expect(() => HoldDosage(sets: 2, seconds: -1), throwsArgumentError);
      expect(HoldDosage(sets: 2, seconds: 20, perSide: true).perSide, isTrue);
    });

    test('compares by value', () {
      expect(
        RepsDosage(sets: 2, reps: 8, perSide: true),
        RepsDosage(sets: 2, reps: 8, perSide: true),
      );
      expect(
        RepsDosage(sets: 2, reps: 8),
        isNot(RepsDosage(sets: 2, reps: 8, perSide: true)),
      );
      expect(
        HoldDosage(sets: 2, seconds: 20),
        isNot(HoldDosage(sets: 2, seconds: 30)),
      );
    });
  });

  group('Exercise', () {
    test('rejects a blank id, name or target', () {
      expect(
        () => Exercise(
          id: ' ',
          name: 'Plank',
          category: ExerciseCategory.core,
          target: 'core',
          cues: const ['Body in one line.'],
          dosage: HoldDosage(sets: 2, seconds: 20),
        ),
        throwsArgumentError,
      );
      expect(
        () => Exercise(
          id: 'plank',
          name: '',
          category: ExerciseCategory.core,
          target: 'core',
          cues: const ['Body in one line.'],
          dosage: HoldDosage(sets: 2, seconds: 20),
        ),
        throwsArgumentError,
      );
      expect(
        () => Exercise(
          id: 'plank',
          name: 'Plank',
          category: ExerciseCategory.core,
          target: '',
          cues: const ['Body in one line.'],
          dosage: HoldDosage(sets: 2, seconds: 20),
        ),
        throwsArgumentError,
      );
    });

    test('requires at least one non-blank cue', () {
      expect(
        () => Exercise(
          id: 'plank',
          name: 'Plank',
          category: ExerciseCategory.core,
          target: 'core',
          cues: const [],
          dosage: HoldDosage(sets: 2, seconds: 20),
        ),
        throwsArgumentError,
      );
      expect(
        () => Exercise(
          id: 'plank',
          name: 'Plank',
          category: ExerciseCategory.core,
          target: 'core',
          cues: const [' '],
          dosage: HoldDosage(sets: 2, seconds: 20),
        ),
        throwsArgumentError,
      );
    });

    test('defaults to no contraindications and keeps lists unmodifiable', () {
      final exercise = _exercise('plank');
      expect(exercise.contraindications, isEmpty);
      expect(() => exercise.cues.add('x'), throwsUnsupportedError);
    });
  });

  group('ExerciseCatalog', () {
    test('rejects duplicate ids', () {
      expect(
        () => ExerciseCatalog([_exercise('plank'), _exercise('plank')]),
        throwsArgumentError,
      );
    });

    test('finds exercises by id and category, keeping order', () {
      final catalog = ExerciseCatalog([
        _exercise('plank'),
        _exercise('cat_cow', category: ExerciseCategory.mobility),
        _exercise('dead_bug'),
      ]);

      expect(catalog.byId('cat_cow')?.category, ExerciseCategory.mobility);
      expect(catalog.byId('missing'), isNull);
      expect(catalog.inCategory(ExerciseCategory.core).map((e) => e.id), [
        'plank',
        'dead_bug',
      ]);
      expect(catalog.inCategory(ExerciseCategory.strength), isEmpty);
      expect(catalog.all.map((e) => e.id), ['plank', 'cat_cow', 'dead_bug']);
    });
  });
}
