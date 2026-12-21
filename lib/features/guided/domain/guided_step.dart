import '../../plan/domain/exercise_dose.dart';
import '../../run/domain/run_interval_plan.dart';

/// What a [GuidedStep] asks of the user.
enum GuidedStepKind {
  /// A short lead-in before a timed exercise, to get into position.
  getReady,

  /// An exercise: a hold against the clock, or reps counted by the user.
  work,

  /// Rest between two sets.
  rest,
}

/// Which side a one-sided exercise is done on.
enum GuidedSide { left, right }

/// One step of a guided session. Immutable and compared by value.
///
/// A step either runs against the clock ([duration] is set: a hold, a rest
/// or the lead-in) or ends when the user taps done ([duration] is null:
/// a set of repetitions). The domain only knows identifiers; the UI turns
/// them into text.
final class GuidedStep {
  const GuidedStep({
    required this.kind,
    this.exercise,
    this.variant,
    this.setNumber = 1,
    this.setCount = 1,
    this.side,
    this.reps,
    this.holdSeconds,
    this.duration,
  }) : assert(
         kind == GuidedStepKind.work || duration != null,
         'rest and lead-in steps are timed',
       );

  final GuidedStepKind kind;

  /// The exercise of a work step, null for rest and lead-in steps.
  final Exercise? exercise;
  final ExerciseVariant? variant;

  /// Position of this set within its exercise, 1-based.
  final int setNumber;
  final int setCount;

  /// The side of a one-sided exercise, else null.
  final GuidedSide? side;

  /// Repetitions of a counted set, else null.
  final int? reps;

  /// How long a hold lasts. For a counted set it is the hold of each rep.
  final int? holdSeconds;

  /// How long a timed step runs, null for a counted set.
  final Duration? duration;

  bool get isTimed => duration != null;
  bool get isWork => kind == GuidedStepKind.work;

  /// The phase this step counts as in the shared interval timer: work is
  /// `run`, rest and lead-in are `walk`. The cues follow from it.
  RunPhase get phase => isWork ? RunPhase.run : RunPhase.walk;

  @override
  bool operator ==(Object other) =>
      other is GuidedStep &&
      other.kind == kind &&
      other.exercise == exercise &&
      other.variant == variant &&
      other.setNumber == setNumber &&
      other.setCount == setCount &&
      other.side == side &&
      other.reps == reps &&
      other.holdSeconds == holdSeconds &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(
    kind,
    exercise,
    variant,
    setNumber,
    setCount,
    side,
    reps,
    holdSeconds,
    duration,
  );

  @override
  String toString() =>
      'GuidedStep(${kind.name} ${exercise?.name ?? ''} '
      '$setNumber/$setCount ${side?.name ?? ''} '
      '${reps == null ? '' : '$reps reps '}'
      '${duration == null ? '' : '${duration!.inSeconds}s'})';
}
