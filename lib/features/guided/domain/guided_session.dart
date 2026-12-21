import '../../plan/domain/exercise_dose.dart';
import '../../run/domain/active_clock.dart';
import '../../run/domain/run_interval_plan.dart';
import '../../run/domain/run_session.dart';
import 'guided_step.dart';

enum GuidedSessionState { ready, running, paused, finished }

/// Immutable state of one guided training session. Every method returns a
/// new session; time is always passed in, so the logic is deterministic.
///
/// The timed steps are an [IntervalPlan], the same timer core as the run
/// session, with work as `run` and rest as `walk`. Counted sets (reps) have
/// no length and end with [done]. Time comes from the `now` argument, not
/// from a tick count: after the phone slept, [tick] moves to the step that
/// is current and reports that one switch, not one per skipped step.
class GuidedSession {
  GuidedSession._({
    required this.steps,
    required IntervalPlan plan,
    required List<int?> planIndex,
    required this.state,
    required this.index,
    required this.stepStart,
    required this.clock,
    required this.completed,
    required this.events,
  }) : _plan = plan,
       _planIndex = planIndex;

  /// A session that has not started. [steps] must not be empty.
  factory GuidedSession.ready(List<GuidedStep> steps) {
    assert(steps.isNotEmpty);
    final planIndex = <int?>[];
    final segments = <IntervalSegment>[];
    for (final step in steps) {
      final duration = step.duration;
      if (duration == null) {
        planIndex.add(null);
      } else {
        planIndex.add(segments.length);
        segments.add(IntervalSegment(step.phase, duration));
      }
    }
    return GuidedSession._(
      steps: List.unmodifiable(steps),
      plan: IntervalPlan(segments),
      planIndex: planIndex,
      state: GuidedSessionState.ready,
      index: 0,
      stepStart: Duration.zero,
      clock: const ActiveClock.stopped(),
      completed: const {},
      events: const [],
    );
  }

  final List<GuidedStep> steps;
  final IntervalPlan _plan;
  final List<int?> _planIndex;
  final GuidedSessionState state;

  /// Index of the current step.
  final int index;

  /// Active time at which the current step began.
  final Duration stepStart;
  final ActiveClock clock;

  /// Indexes of the steps that ran to their end or were marked done.
  /// Skipped steps are not in it.
  final Set<int> completed;

  /// Events of the last transition only; read them after every call.
  final List<RunEvent> events;

  /// Pressing back within this time of a step's start goes to the step
  /// before; later it restarts the current step.
  static const Duration restartAfter = Duration(seconds: 3);

  GuidedStep get current => steps[index];

  /// The step after the current one, null on the last.
  GuidedStep? get next => index + 1 < steps.length ? steps[index + 1] : null;

  bool get isRunning => state == GuidedSessionState.running;
  bool get isFinished => state == GuidedSessionState.finished;

  /// Active time since the start, without pauses.
  Duration activeTime(DateTime now) => clock.elapsed(now);

  /// Time spent in the current step.
  Duration stepElapsed(DateTime now) {
    final d = clock.elapsed(now) - stepStart;
    return d.isNegative ? Duration.zero : d;
  }

  /// Time left in the current timed step, null for a counted set.
  Duration? remaining(DateTime now) {
    final i = _planIndex[index];
    if (i == null) return null;
    final pos = _plan.positionAt(_plan.startOf(i) + stepElapsed(now));
    return pos != null && pos.segmentIndex == i ? pos.remaining : Duration.zero;
  }

  /// How far the current timed step has run, 0 to 1; 0 for a counted set.
  double progress(DateTime now) {
    final length = current.duration;
    if (length == null) return 0;
    final left = remaining(now)!;
    return 1 - left.inMicroseconds / length.inMicroseconds;
  }

  /// Number of work steps, for "set 3 of 12" style counters.
  int get workStepCount => steps.where((s) => s.isWork).length;

  /// How many work steps up to and including the current one.
  int get workStepNumber => steps.take(index + 1).where((s) => s.isWork).length;

  /// Exercises of which every work step was completed.
  Set<Exercise> get completedExercises {
    final all = <Exercise, bool>{};
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      final exercise = step.exercise;
      if (!step.isWork || exercise == null) continue;
      all[exercise] = (all[exercise] ?? true) && completed.contains(i);
    }
    return {
      for (final e in all.entries)
        if (e.value) e.key,
    };
  }

  GuidedSession start(DateTime now) {
    if (state != GuidedSessionState.ready) return _copy(events: const []);
    return _copy(
      state: GuidedSessionState.running,
      clock: clock.resume(now),
      events: [_changed(0)],
    );
  }

  GuidedSession pause(DateTime now) {
    if (!isRunning) return _copy(events: const []);
    return _copy(
      state: GuidedSessionState.paused,
      clock: clock.pause(now),
      events: const [],
    );
  }

  GuidedSession resume(DateTime now) {
    if (state != GuidedSessionState.paused) return _copy(events: const []);
    return _copy(
      state: GuidedSessionState.running,
      clock: clock.resume(now),
      events: const [],
    );
  }

  /// Moves on when the current timed step has run out. Call about every
  /// 250 ms. After a long gap it lands on the step that is current at
  /// [now] and reports only that switch.
  GuidedSession tick(DateTime now) {
    if (!isRunning) return _copy(events: const []);
    var at = index;
    var start = stepStart;
    var done = completed;
    final active = clock.elapsed(now);
    while (true) {
      final length = steps[at].duration;
      if (length == null || active - start < length) break;
      done = {...done, at};
      start += length;
      at++;
      if (at == steps.length) {
        return _finished(done, at: start, now: now);
      }
    }
    if (at == index) return _copy(events: const []);
    return _copy(
      index: at,
      stepStart: start,
      completed: done,
      events: [_changed(at)],
    );
  }

  /// The user is done with the current counted set. Also ends a timed step
  /// early and counts it as done.
  GuidedSession done(DateTime now) {
    if (!isRunning) return _copy(events: const []);
    return _advance(now, complete: true);
  }

  /// Moves to the next step without counting the current one as done.
  GuidedSession skip(DateTime now) {
    if (!isRunning) return _copy(events: const []);
    return _advance(now, complete: false);
  }

  /// Restarts the current step, or goes to the one before when the current
  /// one has only just begun. Works while paused; the clock stays stopped.
  GuidedSession back(DateTime now) {
    if (state != GuidedSessionState.running &&
        state != GuidedSessionState.paused) {
      return _copy(events: const []);
    }
    final active = clock.elapsed(now);
    final target = stepElapsed(now) > restartAfter || index == 0
        ? index
        : index - 1;
    return _copy(
      index: target,
      stepStart: active,
      completed: {...completed}..removeWhere((i) => i >= target),
      events: target == index || !isRunning ? const [] : [_changed(target)],
    );
  }

  /// Ends the session early. The steps done so far stay counted.
  GuidedSession finish(DateTime now) {
    if (state != GuidedSessionState.running &&
        state != GuidedSessionState.paused) {
      return _copy(events: const []);
    }
    return _copy(
      state: GuidedSessionState.finished,
      clock: clock.pause(now),
      events: const [],
    );
  }

  GuidedSession _advance(DateTime now, {required bool complete}) {
    final done = complete ? {...completed, index} : completed;
    final at = index + 1;
    final active = clock.elapsed(now);
    if (at == steps.length) return _finished(done, at: active, now: now);
    return _copy(
      index: at,
      stepStart: active,
      completed: done,
      events: [_changed(at)],
    );
  }

  /// [at] is the active time the session really ended: after a long gap
  /// the steps ran out before [now].
  GuidedSession _finished(
    Set<int> done, {
    required Duration at,
    required DateTime now,
  }) => _copy(
    state: GuidedSessionState.finished,
    index: steps.length - 1,
    completed: done,
    clock: clock.pause(now).seek(at, now),
    events: const [PlanCompleted()],
  );

  RunEvent _changed(int i) =>
      PhaseChanged(segmentIndex: i, phase: steps[i].phase);

  GuidedSession _copy({
    GuidedSessionState? state,
    int? index,
    Duration? stepStart,
    ActiveClock? clock,
    Set<int>? completed,
    List<RunEvent>? events,
  }) => GuidedSession._(
    steps: steps,
    plan: _plan,
    planIndex: _planIndex,
    state: state ?? this.state,
    index: index ?? this.index,
    stepStart: stepStart ?? this.stepStart,
    clock: clock ?? this.clock,
    completed: completed ?? this.completed,
    events: events ?? this.events,
  );
}
