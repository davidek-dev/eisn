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
/// dosage: {sets, reps | holdSeconds, perSide?}, contraindications}]}`.
/// Throws [FormatException] naming the offending entry if anything is
/// missing, mistyped or violates a domain rule.
ExerciseCatalog decodeExerciseCatalog(String source) {
  final Object? document;
  try {
    document = jsonDecode(source);
  } on FormatException catch (e) {
    throw FormatException('exercise library is not valid JSON: ${e.message}');
  }
  if (document case {'exercises': final List<Object?> entries}) {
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

Exercise _decodeEntry(Object? entry, int index) {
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
