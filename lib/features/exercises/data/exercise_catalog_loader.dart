import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/exercise.dart';

/// Asset key of the seed exercise library.
///
/// Content comes from `tool/reference/plan_generator/` (`sessions.py`
/// morning routine, short activation, stretching and gym blocks, `mk.py`
/// post-run strength, exercise glossary in `build.py`). Default doses are
/// the dose at the exercise's first appearance in that reference.
const exerciseCatalogAsset = 'assets/exercises/exercises.json';

/// Loads the exercise library from the app's asset bundle.
class ExerciseCatalogLoader {
  ExerciseCatalogLoader(this._bundle);

  final AssetBundle _bundle;

  /// Reads and validates [exerciseCatalogAsset]. Throws [FormatException]
  /// if any entry is invalid.
  Future<ExerciseCatalog> load() async =>
      decodeExerciseCatalog(await _bundle.loadString(exerciseCatalogAsset));
}

/// Parses the exercise library JSON document.
///
/// Expected shape: `{"exercises": [{id, name, category, target, cues,
/// dosage: {sets, reps | holdSeconds, perSide?}, contraindications,
/// advancedDose?}]}`.
/// Throws [FormatException] naming the offending entry if anything is
/// missing, mistyped, unknown (a key at any level that is not part of the
/// shape, usually a typo) or violates a domain rule, and if the library
/// has no exercises.
ExerciseCatalog decodeExerciseCatalog(String source) {
  final Object? document;
  try {
    document = jsonDecode(source);
  } on FormatException catch (e) {
    throw FormatException('exercise library is not valid JSON: ${e.message}');
  }
  if (document case {'exercises': final List<Object?> entries}) {
    _rejectUnknownKeys(document, _rootKeys, 'exercise library');
    if (entries.isEmpty) {
      throw const FormatException('exercise library has no exercises');
    }
    final exercises = <Exercise>[];
    for (var i = 0; i < entries.length; i++) {
      exercises.add(_decodeEntry(entries[i], i));
    }
    try {
      return ExerciseCatalog(exercises);
    } on ArgumentError catch (e) {
      throw FormatException(
        'exercise library: ${e.message}: ${e.invalidValue}',
      );
    }
  }
  throw const FormatException(
    'exercise library must be an object with an "exercises" list',
  );
}

const _rootKeys = {'exercises'};
const _exerciseKeys = {
  'id',
  'name',
  'category',
  'target',
  'cues',
  'dosage',
  'contraindications',
  'advancedDose',
};
const _dosageKeys = {'sets', 'reps', 'holdSeconds', 'perSide'};

/// Map patterns accept extra keys, so a misspelled optional key would be
/// dropped silently. This makes every unknown key an error.
void _rejectUnknownKeys(
  Map<Object?, Object?> json,
  Set<String> known,
  String where,
) {
  for (final key in json.keys) {
    if (!known.contains(key)) {
      throw FormatException('$where has unknown key "$key"');
    }
  }
}

Exercise _decodeEntry(Object? entry, int index) {
  if (entry is Map<String, Object?>) {
    final label = switch (entry['id']) {
      final String id => 'exercise #$index ("$id")',
      _ => 'exercise #$index',
    };
    _rejectUnknownKeys(entry, _exerciseKeys, label);
    if (entry['dosage'] case final Map<String, Object?> dosage) {
      _rejectUnknownKeys(dosage, _dosageKeys, '$label dosage');
    }
  }
  if (entry case {
    'id': final String id,
    'name': final String name,
    'category': final String category,
    'target': final String target,
    'cues': final List<Object?> cues,
    'dosage': final Map<String, Object?> dosage,
    'contraindications': final List<Object?> contraindications,
  }) {
    try {
      return Exercise(
        id: id,
        name: name,
        category: ExerciseCategory.parse(category),
        target: target,
        cues: _strings(cues, 'cues'),
        dosage: _decodeDosage(dosage),
        contraindications: _strings(contraindications, 'contraindications'),
        advancedDose: switch (entry['advancedDose']) {
          null => false,
          final bool value => value,
          _ => throw const FormatException('advancedDose must be a bool'),
        },
      );
    } on ArgumentError catch (e) {
      throw FormatException(
        'exercise "$id": ${e.name ?? 'value'} ${e.message}: ${e.invalidValue}',
      );
    } on FormatException catch (e) {
      throw FormatException('exercise "$id": ${e.message}');
    }
  }
  throw FormatException(
    'exercise #$index is missing a field or has a wrong type',
  );
}

Dosage _decodeDosage(Map<String, Object?> json) {
  final perSide = switch (json['perSide']) {
    null => false,
    final bool value => value,
    _ => throw const FormatException('dosage.perSide must be a bool'),
  };
  return switch (json) {
    {'sets': final int sets, 'reps': final int reps}
        when !json.containsKey('holdSeconds') =>
      RepsDosage(sets: sets, reps: reps, perSide: perSide),
    {'sets': final int sets, 'holdSeconds': final int seconds}
        when !json.containsKey('reps') =>
      HoldDosage(sets: sets, seconds: seconds, perSide: perSide),
    _ => throw const FormatException(
      'dosage needs integer sets and exactly one of reps or holdSeconds',
    ),
  };
}

List<String> _strings(List<Object?> values, String field) => [
  for (final value in values)
    if (value is String)
      value
    else
      throw FormatException('$field must contain only strings'),
];
