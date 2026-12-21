import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../cues/data/cue_providers.dart';
import '../../cues/domain/cue.dart';
import '../../cues/presentation/cue_settings_view_model.dart';
import '../../plan/domain/run_walk_plan.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/domain/training_session.dart';
import '../../plan/presentation/today_view_model.dart';
import '../data/guided_providers.dart';
import '../domain/guided_session.dart';
import '../domain/guided_steps.dart';
import '../domain/guided_target.dart';

part 'guided_view_model.g.dart';

/// What the guided screen shows: the session and the time it was read at.
final class GuidedState {
  const GuidedState({required this.session, required this.now, this.followUp});

  /// For the strength target: what follows today's run. Stretching is
  /// stored and named as such, not as strength.
  final FollowUpKind? followUp;

  final GuidedSession session;

  /// The time of the last update. The ring animates between updates.
  final DateTime now;

  /// Whole seconds left in a timed step, rounded up; null for reps.
  int? get secondsLeft {
    final left = session.remaining(now);
    return left == null ? null : (left.inMilliseconds / 1000).ceil();
  }
}

/// Thrown when today has nothing to guide, for example a rest day.
class NothingToGuide implements Exception {
  const NothingToGuide();
}

/// ViewModel of the guided training screen (EIS-21).
///
/// Reads the doses of [target] from today's plan, runs a [GuidedSession] on
/// a timer, plays a cue at every switch and keeps the screen awake while
/// it runs. Time is read from [guidedClockProvider] on every tick, so a
/// session that was suspended catches up with the clock.
@riverpod
class GuidedViewModel extends _$GuidedViewModel {
  Timer? _timer;
  FollowUpKind? _followUp;

  static const _tickEvery = Duration(milliseconds: 250);

  @override
  Future<GuidedState> build(GuidedTarget target) async {
    // Listened to, not watched: it stays alive for the log write at the
    // end, and a change of the day's state does not restart the session.
    ref.listen(todayViewModelProvider, (_, _) {});
    final today = await ref.read(todayViewModelProvider.future);
    final doses = switch (target) {
      GuidedTarget.morningRoutine => today.plan.morningRoutine?.exercises,
      GuidedTarget.strength => today.plan.runWalk?.followUpExercises,
    };
    if (doses == null || doses.isEmpty) throw const NothingToGuide();
    if (target == GuidedTarget.strength) {
      _followUp = today.plan.runWalk?.followUp;
    }
    // The cue settings are needed at the first switch; load them now.
    unawaited(
      ref
          .read(cueSettingsViewModelProvider.future)
          .then<void>((_) {})
          .catchError((_) {}),
    );
    final awake = ref.read(screenAwakeProvider);
    ref.onDispose(() {
      _timer?.cancel();
      unawaited(awake.release());
    });
    return GuidedState(
      session: GuidedSession.ready(guidedStepsFor(doses)),
      now: ref.read(guidedClockProvider)(),
      followUp: _followUp,
    );
  }

  GuidedSession? get _session => state.value?.session;
  DateTime get _now => ref.read(guidedClockProvider)();

  void start() => _run((s, now) => s.start(now));
  void pause() => _run((s, now) => s.pause(now));
  void resume() => _run((s, now) => s.resume(now));
  void done() => _run((s, now) => s.done(now));
  void skip() => _run((s, now) => s.skip(now));
  void back() => _run((s, now) => s.back(now));
  void finishEarly() => _run((s, now) => s.finish(now));

  SessionKind get _kind => switch (target) {
    GuidedTarget.morningRoutine => SessionKind.mobility,
    GuidedTarget.strength =>
      _followUp == FollowUpKind.stretching
          ? SessionKind.mobility
          : SessionKind.strength,
  };

  String get _title => switch (target) {
    GuidedTarget.morningRoutine => routineLogTitle,
    GuidedTarget.strength =>
      _followUp == FollowUpKind.stretching
          ? stretchingLogTitle
          : strengthLogTitle,
  };

  /// Stores the finished session in the training log: the session row for
  /// today, [log] and a tick for each exercise that was done. Returns
  /// false when it could not be stored.
  Future<bool> saveLog(TrainingLog log) async {
    final session = _session;
    final today = ref.read(todayViewModelProvider.notifier);
    if (session == null) return true;
    return today.saveGuidedSession(
      kind: _kind,
      title: _title,
      log: log,
      plannedMinutes: _minutes(session.activeTime(_now)),
      // Only the morning routine has a checklist; the strength exercises
      // overlap with it and must not tick it.
      completed: target == GuidedTarget.morningRoutine
          ? session.completedExercises
          : const {},
    );
  }

  /// Whole minutes, at least one.
  static int _minutes(Duration d) => (d.inSeconds / 60).round().clamp(1, 1440);

  void _run(GuidedSession Function(GuidedSession s, DateTime now) change) {
    final session = _session;
    if (session == null) return;
    _apply(change(session, _now));
  }

  void _onTick() {
    final session = _session;
    if (session == null) return;
    final now = _now;
    final next = session.tick(now);
    final before = state.value!;
    final after = GuidedState(session: next, now: now, followUp: _followUp);
    // Only a new second, a switch or an end changes what is on screen.
    if (next.events.isNotEmpty ||
        next.index != session.index ||
        after.secondsLeft != before.secondsLeft) {
      _apply(next, now: now);
    }
  }

  void _apply(GuidedSession next, {DateTime? now}) {
    final at = now ?? _now;
    final previous = _session;
    state = AsyncData(GuidedState(session: next, now: at, followUp: _followUp));
    for (final event in next.events) {
      final cue = cueForRunEvent(event);
      if (cue != null) unawaited(_play(cue));
    }
    if (previous?.isRunning != next.isRunning) {
      final awake = ref.read(screenAwakeProvider);
      if (next.isRunning) {
        _timer ??= Timer.periodic(_tickEvery, (_) => _onTick());
        unawaited(awake.hold());
      } else {
        _timer?.cancel();
        _timer = null;
        unawaited(awake.release());
      }
    }
  }

  Future<void> _play(Cue cue) async {
    try {
      final settings =
          ref.read(cueSettingsViewModelProvider).value ?? const CueSettings();
      await ref.read(cueServiceProvider).play(cue, settings);
    } on Object {
      // A cue that fails must not stop the session.
    }
  }
}
