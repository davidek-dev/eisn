import 'dart:convert';

import 'package:eisn/features/exercises/data/exercise_catalog_loader.dart';
import 'package:eisn/features/exercises/domain/exercise.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _entry({
  String id = 'plank',
  String category = 'core',
  Map<String, Object?>? dosage,
}) => {
  'id': id,
  'name': 'Plank',
  'category': category,
  'target': 'core',
  'cues': ['Elbows under shoulders.'],
  'dosage': dosage ?? {'sets': 2, 'holdSeconds': 20},
  'contraindications': <String>[],
};

String _doc(List<Map<String, Object?>> entries) =>
    jsonEncode({'exercises': entries});

void main() {
  group('decodeExerciseCatalog', () {
    test('reads reps and hold dosages', () {
      final catalog = decodeExerciseCatalog(
        _doc([
          _entry(),
          _entry(
            id: 'dead_bug',
            dosage: {'sets': 2, 'reps': 6, 'perSide': true},
          ),
        ]),
      );

      expect(catalog.byId('plank')!.dosage, HoldDosage(sets: 2, seconds: 20));
      expect(
        catalog.byId('dead_bug')!.dosage,
        RepsDosage(sets: 2, reps: 6, perSide: true),
      );
      expect(catalog.byId('plank')!.category, ExerciseCategory.core);
    });

    test('rejects an unknown category', () {
      expect(
        () => decodeExerciseCatalog(_doc([_entry(category: 'cardio')])),
        throwsFormatException,
      );
    });

    test('rejects a dosage with both reps and hold time', () {
      expect(
        () => decodeExerciseCatalog(
          _doc([
            _entry(dosage: {'sets': 2, 'reps': 10, 'holdSeconds': 20}),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects a dosage with neither reps nor hold time', () {
      expect(
        () => decodeExerciseCatalog(
          _doc([
            _entry(dosage: {'sets': 2}),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects zero or negative numbers', () {
      expect(
        () => decodeExerciseCatalog(
          _doc([
            _entry(dosage: {'sets': 0, 'reps': 10}),
          ]),
        ),
        throwsFormatException,
      );
      expect(
        () => decodeExerciseCatalog(
          _doc([
            _entry(dosage: {'sets': 2, 'holdSeconds': -5}),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects duplicate ids', () {
      expect(
        () => decodeExerciseCatalog(_doc([_entry(), _entry()])),
        throwsFormatException,
      );
    });

    test('rejects missing or mistyped fields', () {
      final noName = _entry()..remove('name');
      final numericCues = _entry()..['cues'] = [1, 2];
      expect(
        () => decodeExerciseCatalog(_doc([noName])),
        throwsFormatException,
      );
      expect(
        () => decodeExerciseCatalog(_doc([numericCues])),
        throwsFormatException,
      );
      expect(() => decodeExerciseCatalog('[]'), throwsFormatException);
      expect(() => decodeExerciseCatalog('not json'), throwsFormatException);
    });
  });

  group('seed asset', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    late ExerciseCatalog catalog;
    late List<Map<String, Object?>> raw;

    setUpAll(() async {
      // Loading through rootBundle also proves the pubspec assets entry.
      catalog = await ExerciseCatalogLoader(rootBundle).load();
      final text = await rootBundle.loadString(exerciseCatalogAsset);
      raw =
          ((jsonDecode(text) as Map<String, Object?>)['exercises']!
                  as List<Object?>)
              .cast<Map<String, Object?>>();
    });

    test('has about 30 exercises', () {
      expect(catalog.all.length, inInclusiveRange(25, 40));
      expect(catalog.all.length, raw.length);
    });

    test('ids are unique snake_case', () {
      final ids = catalog.all.map((e) => e.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final id in ids) {
        expect(id, matches(RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)*$')));
      }
    });

    test('every entry has a valid category and either reps or hold', () {
      for (final entry in raw) {
        final id = entry['id'];
        expect(
          ExerciseCategory.values.map((c) => c.name),
          contains(entry['category']),
          reason: '$id category',
        );
        final dosage = entry['dosage']! as Map<String, Object?>;
        expect(
          dosage.containsKey('reps') != dosage.containsKey('holdSeconds'),
          isTrue,
          reason: '$id needs exactly one of reps or holdSeconds',
        );
      }
    });

    test('covers every category', () {
      for (final category in ExerciseCategory.values) {
        expect(catalog.inCategory(category), isNotEmpty, reason: category.name);
      }
    });

    test('contains the core of the morning routine and runner strength', () {
      for (final id in [
        'plank',
        'side_plank',
        'dead_bug',
        'glute_bridge',
        'calf_raise',
        'single_leg_stand',
        'cat_cow',
      ]) {
        expect(catalog.byId(id), isNotNull, reason: id);
      }
    });
  });

  test('loader reads from the injected bundle', () async {
    final bundle = _StringBundle(_doc([_entry()]));
    final catalog = await ExerciseCatalogLoader(bundle).load();
    expect(bundle.requestedKey, exerciseCatalogAsset);
    expect(catalog.all.single.id, 'plank');
  });
}

class _StringBundle extends CachingAssetBundle {
  _StringBundle(this._content);

  final String _content;
  String? requestedKey;

  @override
  Future<ByteData> load(String key) async {
    requestedKey = key;
    return ByteData.sublistView(utf8.encode(_content));
  }
}
