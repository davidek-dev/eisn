/// Turns prescribed exercises into timed steps: get ready, work, switch
/// sides, rest. Pure Dart.
///
/// Sets, repetitions, hold times and rests come from the plan or the
/// library and are never changed here. The rest of the timing is pacing,
/// so the training can move on by itself. It is documented, with its
/// source, in `docs/sources/guided-training.md`.
library;

import '../../exercises/domain/exercise.dart' as catalog;
import '../../plan/domain/exercise_catalog_id.dart';
import '../../plan/domain/exercise_dose.dart';

/// Pacing of a guided training. Not a training rule: the user can always
/// pause, go back or move on.
abstract final class GuidedPacing {
  /// Before the first exercise.
  static const ready = Duration(seconds: 10);

  /// Between the left and the right side.
  static const switchSides = Duration(seconds: 5);

  /// Between two sets when the plan names no rest.
  static const betweenSets = Duration(seconds: 10);

  /// Between two exercises, to get into the next position.
  static const betweenExercises = Duration(seconds: 15);

  /// One repetition without a hold: the middle of the 2 to 4 s of a
  /// moderate lifting speed.
  static const repSeconds = 3;

  /// Exercises whose cues ask for a slower repetition: cat-cow follows the
  /// breath, the slow calf raise lowers over 3 s.
  static const slowRepSeconds = {
    'cat_cow': 6,
    'single_leg_calf_raise_slow_lowering': 5,
  };

  /// Exercises that alternate sides with every repetition, so both sides
  /// are one step.
  static const alternating = {'dead_bug', 'plank_shoulder_taps'};
}

/// One exercise of a guided training with what is prescribed.
final class GuidedExercise {
  const GuidedExercise({
    required this.catalogId,
    required this.sets,
    this.reps,
    this.holdSeconds,
    this.perSide = false,
    this.restSeconds,
    this.dose,
  }) : assert(reps != null || holdSeconds != null);

  factory GuidedExercise.fromDose(ExerciseDose dose) => GuidedExercise(
    catalogId: catalogIdOf(dose),
    sets: dose.sets,
    reps: dose.reps,
    holdSeconds: dose.holdSeconds,
    perSide: dose.perSide,
    restSeconds: dose.restSeconds,
    dose: dose,
  );

  factory GuidedExercise.fromLibrary(catalog.Exercise exercise) {
    final dosage = exercise.dosage;
    return GuidedExercise(
      catalogId: exercise.id,
      sets: dosage.sets,
      perSide: dosage.perSide,
      reps: dosage is catalog.RepsDosage ? dosage.reps : null,
      holdSeconds: dosage is catalog.HoldDosage ? dosage.seconds : null,
    );
  }

  /// Id in the exercise library, for the name and the technique cues.
  final String catalogId;
  final int sets;

  /// Repetitions per set (and per side with [perSide]), null for a hold.
  final int? reps;

  /// Hold per set, or per repetition when [reps] is set too.
  final int? holdSeconds;
  final bool perSide;

  /// Rest between sets when the plan names one.
  final int? restSeconds;

  /// The dose of the plan, null for an exercise from the catalog.
  final ExerciseDose? dose;

  /// Whether left and right are separate steps.
  bool get splitsSides =>
      perSide && !GuidedPacing.alternating.contains(catalogId);

  /// How long one work step takes.
  Duration get workTime {
    final reps = this.reps;
    if (reps == null) return Duration(seconds: holdSeconds!);
    final rep =
        GuidedPacing.slowRepSeconds[catalogId] ?? GuidedPacing.repSeconds;
    final both = perSide && !splitsSides ? 2 : 1;
    return Duration(seconds: reps * both * (rep + (holdSeconds ?? 0)));
  }
}

enum GuidedStepKind { ready, work, switchSides, rest }

enum GuidedSide { left, right }

/// One step on the screen. For a pause, the exercise, set and side are the
/// ones that come next, so the user can already get into position.
final class GuidedStep {
  const GuidedStep({
    required this.kind,
    required this.exercise,
    required this.set,
    required this.duration,
    this.side,
  });

  final GuidedStepKind kind;

  /// Index into [GuidedPlan.exercises].
  final int exercise;

  /// The set, from 1.
  final int set;
  final Duration duration;

  /// Null when both sides work together or take turns.
  final GuidedSide? side;

  bool get isWork => kind == GuidedStepKind.work;
}

/// All steps of a guided training, in order. The first is
/// [GuidedStepKind.ready], the last is work.
final class GuidedPlan {
  GuidedPlan(List<GuidedExercise> exercises)
    : exercises = List.unmodifiable(exercises),
      steps = List.unmodifiable(_stepsFor(exercises)) {
    if (exercises.isEmpty) {
      throw ArgumentError.value(exercises, 'exercises', 'must not be empty');
    }
  }

  final List<GuidedExercise> exercises;
  final List<GuidedStep> steps;

  /// Time of all steps when nothing is skipped or paused.
  Duration get total =>
      steps.fold(Duration.zero, (sum, step) => sum + step.duration);

  static Iterable<GuidedStep> _stepsFor(List<GuidedExercise> exercises) sync* {
    for (final (index, exercise) in exercises.indexed) {
      final sides = exercise.splitsSides
          ? const [GuidedSide.left, GuidedSide.right]
          : const [null];
      for (var set = 1; set <= exercise.sets; set++) {
        for (final side in sides) {
          final (kind, pause) = side == GuidedSide.right
              ? (GuidedStepKind.switchSides, GuidedPacing.switchSides)
              : set > 1
              ? (
                  GuidedStepKind.rest,
                  switch (exercise.restSeconds) {
                    final seconds? => Duration(seconds: seconds),
                    null => GuidedPacing.betweenSets,
                  },
                )
              : index > 0
              ? (GuidedStepKind.rest, GuidedPacing.betweenExercises)
              : (GuidedStepKind.ready, GuidedPacing.ready);
          yield GuidedStep(
            kind: kind,
            exercise: index,
            set: set,
            side: side,
            duration: pause,
          );
          yield GuidedStep(
            kind: GuidedStepKind.work,
            exercise: index,
            set: set,
            side: side,
            duration: exercise.workTime,
          );
        }
      }
    }
  }
}
