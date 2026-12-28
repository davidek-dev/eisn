import 'guided_plan.dart';

/// Where a guided training stands. Immutable and without a clock: the view
/// model tells it how much time has passed with [advance].
final class GuidedSession {
  GuidedSession(this.plan)
    : index = 0,
      inStep = Duration.zero,
      active = Duration.zero,
      isRunning = false,
      isFinished = false,
      doneSteps = const {};

  const GuidedSession._({
    required this.plan,
    required this.index,
    required this.inStep,
    required this.active,
    required this.isRunning,
    required this.isFinished,
    required this.doneSteps,
  });

  /// A work step that is left early still counts from this share on:
  /// repetitions are often faster than the pacing. Below it the step was
  /// skipped.
  static const doneShare = 1 / 3;

  /// Going back within this time leaves for the step before, later it
  /// restarts the current one, like a music player.
  static const restartAfter = Duration(seconds: 3);

  final GuidedPlan plan;

  /// The current step. Stays on the last one when finished.
  final int index;

  /// Time spent in the current step.
  final Duration inStep;

  /// Time the training ran, without breaks.
  final Duration active;
  final bool isRunning;
  final bool isFinished;

  /// Indices of the work steps that count as done.
  final Set<int> doneSteps;

  GuidedStep get step => plan.steps[index];

  GuidedExercise get exercise => plan.exercises[step.exercise];

  Duration get remaining => step.duration - inStep;

  /// 0 to 1, how much of the current step has passed.
  double get progress =>
      (inStep.inMicroseconds / step.duration.inMicroseconds).clamp(0.0, 1.0);

  GuidedStep? get nextStep =>
      index + 1 < plan.steps.length ? plan.steps[index + 1] : null;

  /// Indices of the exercises with every work step done.
  Set<int> get completedExercises => {
    for (var e = 0; e < plan.exercises.length; e++)
      if (plan.steps.indexed
          .where((s) => s.$2.exercise == e && s.$2.isWork)
          .every((s) => doneSteps.contains(s.$1)))
        e,
  };

  GuidedSession start() => isFinished ? this : _copyWith(isRunning: true);

  GuidedSession pause() => _copyWith(isRunning: false);

  /// Lets [delta] pass, across as many steps as it covers. Nothing happens
  /// while paused.
  GuidedSession advance(Duration delta) {
    var session = this;
    var left = delta;
    while (session.isRunning && left > Duration.zero) {
      final remaining = session.remaining;
      if (left < remaining) {
        return session._copyWith(
          inStep: session.inStep + left,
          active: session.active + left,
        );
      }
      left -= remaining;
      session = session
          ._copyWith(
            inStep: session.step.duration,
            active: session.active + remaining,
          )
          .next();
    }
    return session;
  }

  /// Moves on to the next step, or finishes after the last one.
  GuidedSession next() {
    if (isFinished) return this;
    final counts = step.isWork && progress >= doneShare;
    final done = counts ? {...doneSteps, index} : doneSteps;
    if (index + 1 == plan.steps.length) {
      return _copyWith(doneSteps: done, isRunning: false, isFinished: true);
    }
    return _copyWith(index: index + 1, inStep: Duration.zero, doneSteps: done);
  }

  /// Restarts the current work step, or goes back to the one before. Steps
  /// done stay done.
  GuidedSession back() {
    if (isFinished) return this;
    var target = index;
    if (!step.isWork || inStep < restartAfter) {
      target--;
      while (target > 0 && !plan.steps[target].isWork) {
        target--;
      }
    }
    return _copyWith(index: target < 0 ? 0 : target, inStep: Duration.zero);
  }

  /// Ends the training here.
  GuidedSession finish() => _copyWith(isRunning: false, isFinished: true);

  GuidedSession _copyWith({
    int? index,
    Duration? inStep,
    Duration? active,
    bool? isRunning,
    bool? isFinished,
    Set<int>? doneSteps,
  }) => GuidedSession._(
    plan: plan,
    index: index ?? this.index,
    inStep: inStep ?? this.inStep,
    active: active ?? this.active,
    isRunning: isRunning ?? this.isRunning,
    isFinished: isFinished ?? this.isFinished,
    doneSteps: doneSteps ?? this.doneSteps,
  );
}
