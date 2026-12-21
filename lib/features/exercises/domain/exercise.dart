/// Which part of a routine an exercise belongs to.
enum ExerciseCategory {
  mobility,
  core,
  stability,
  strength;

  /// Reads a category from its stored [name]. Throws [ArgumentError] for
  /// unknown names, so corrupt content fails loudly instead of silently.
  static ExerciseCategory parse(String name) =>
      ExerciseCategory.values.firstWhere(
        (category) => category.name == name,
        orElse: () =>
            throw ArgumentError.value(name, 'name', 'unknown category'),
      );
}

/// Default prescription of an exercise: either sets of repetitions or sets
/// of a timed hold.
sealed class Dosage {
  Dosage({required this.sets, required this.perSide}) {
    _requirePositive(sets, 'sets');
  }

  /// Number of sets.
  final int sets;

  /// Whether the reps or the hold apply to each side (leg, arm) separately.
  final bool perSide;
}

/// Sets of [reps] repetitions, for example 2 x 12.
final class RepsDosage extends Dosage {
  RepsDosage({required super.sets, required this.reps, super.perSide = false}) {
    _requirePositive(reps, 'reps');
  }

  final int reps;

  @override
  bool operator ==(Object other) =>
      other is RepsDosage &&
      other.sets == sets &&
      other.reps == reps &&
      other.perSide == perSide;

  @override
  int get hashCode => Object.hash(RepsDosage, sets, reps, perSide);

  @override
  String toString() => 'RepsDosage($sets x $reps, perSide: $perSide)';
}

/// Sets of a hold of [seconds], for example 2 x 20 s.
final class HoldDosage extends Dosage {
  HoldDosage({
    required super.sets,
    required this.seconds,
    super.perSide = false,
  }) {
    _requirePositive(seconds, 'seconds');
  }

  final int seconds;

  @override
  bool operator ==(Object other) =>
      other is HoldDosage &&
      other.sets == sets &&
      other.seconds == seconds &&
      other.perSide == perSide;

  @override
  int get hashCode => Object.hash(HoldDosage, sets, seconds, perSide);

  @override
  String toString() => 'HoldDosage($sets x $seconds s, perSide: $perSide)';
}

/// One exercise from the library: what it is, how to do it and its default
/// dose. Immutable. The text is content data (English), not UI chrome.
///
/// Where each dose, cue and target in the seed library comes from, and
/// which ones still need an owner check, is in `docs/sources/exercises.md`.
final class Exercise {
  Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.target,
    required List<String> cues,
    required this.dosage,
    List<String> contraindications = const [],
    this.advancedDose = false,
  }) : cues = List.unmodifiable(cues),
       contraindications = List.unmodifiable(contraindications) {
    _requireText(id, 'id');
    _requireText(name, 'name');
    _requireText(target, 'target');
    if (this.cues.isEmpty) {
      throw ArgumentError.value(cues, 'cues', 'needs at least one cue');
    }
    for (final cue in this.cues) {
      _requireText(cue, 'cues');
    }
    for (final item in this.contraindications) {
      _requireText(item, 'contraindications');
    }
  }

  /// Stable key, snake_case. Plans and logs refer to exercises by this id.
  final String id;
  final String name;
  final ExerciseCategory category;

  /// Muscles or body region the exercise works.
  final String target;

  /// Short technique cues, in order.
  final List<String> cues;
  final Dosage dosage;

  /// Situations in which to skip or stop the exercise. May be empty.
  final List<String> contraindications;

  /// Whether the default [dosage] is the dose of an advanced phase of the
  /// plan, not a starting dose. The detail screen then says so.
  final bool advancedDose;
}

/// The full exercise library, in content order, with unique ids.
final class ExerciseCatalog {
  ExerciseCatalog(Iterable<Exercise> exercises)
    : all = List.unmodifiable(exercises) {
    final seen = <String>{};
    for (final exercise in all) {
      if (!seen.add(exercise.id)) {
        throw ArgumentError.value(exercise.id, 'exercises', 'duplicate id');
      }
    }
  }

  final List<Exercise> all;

  /// The exercise with [id], or `null` if there is none.
  Exercise? byId(String id) {
    for (final exercise in all) {
      if (exercise.id == id) return exercise;
    }
    return null;
  }

  /// All exercises of [category], in content order.
  List<Exercise> inCategory(ExerciseCategory category) =>
      List.unmodifiable(all.where((e) => e.category == category));
}

void _requirePositive(int value, String name) {
  if (value <= 0) {
    throw ArgumentError.value(value, name, 'must be positive');
  }
}

void _requireText(String value, String name) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, name, 'must not be blank');
  }
}
