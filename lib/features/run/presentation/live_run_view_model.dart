import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../cues/data/cue_providers.dart';
import '../../cues/domain/cue.dart';
import '../../cues/presentation/cue_settings_view_model.dart';
import '../../plan/presentation/today_view_model.dart';
import '../data/geolocator_position_source.dart';
import '../data/run_providers.dart';
import '../data/run_repository.dart';
import '../data/run_tracker.dart';
import '../domain/plan_interval_plan.dart';
import '../domain/run_interval_plan.dart';
import '../domain/run_session.dart';

part 'live_run_view_model.g.dart';

/// Where the live run is.
enum LiveRunStage {
  /// Not started: the plan is shown and the start button is waiting.
  ready,

  /// Running or paused, see [RunSession.state].
  active,

  /// Finished by the user, being stored.
  saving,

  /// Finished and stored (or storing failed, see
  /// [LiveRunState.saveFailed]).
  finished,
}

/// What the live run screen shows. Immutable.
class LiveRunState {
  const LiveRunState({
    required this.stage,
    required this.session,
    required this.now,
    required this.plannedRun,
    this.locationLost = false,
    this.saveFailed = false,
    this.runId,
  });

  final LiveRunStage stage;

  /// The session of the run, with its route. Contains location data:
  /// never log it.
  final RunSession session;

  /// The tracker's clock at the last update, the same clock the session
  /// runs on.
  final DateTime now;

  /// Whether this run belongs to today's planned run in the training plan.
  final bool plannedRun;

  /// The location stream failed (location switched off, permission gone).
  final bool locationLost;

  /// Storing the finished run failed. [LiveRunViewModel.retrySave] tries
  /// again.
  final bool saveFailed;

  /// Id of the stored run.
  final int? runId;

  bool get isPaused => session.state == RunSessionState.paused;

  /// The block the runner is in now, null without a plan or after its end.
  IntervalPosition? get position => session.intervalAt(now);

  /// The block after the current one, null in the last block.
  IntervalSegment? get nextSegment {
    final pos = position;
    if (pos == null) return null;
    final segments = session.plan.segments;
    final next = pos.segmentIndex + 1;
    return next < segments.length ? segments[next] : null;
  }

  /// True when the plan has intervals and all of them are over.
  bool get planDone =>
      session.plan.isCompleteAt(session.movingTimeAt(now)) &&
      !session.plan.isEmpty;

  LiveRunState copyWith({
    LiveRunStage? stage,
    RunSession? session,
    DateTime? now,
    bool? locationLost,
    bool? saveFailed,
    int? runId,
  }) => LiveRunState(
    stage: stage ?? this.stage,
    session: session ?? this.session,
    now: now ?? this.now,
    plannedRun: plannedRun,
    locationLost: locationLost ?? this.locationLost,
    saveFailed: saveFailed ?? this.saveFailed,
    runId: runId ?? this.runId,
  );
}

/// ViewModel of the live run screen (EIS-102).
///
/// Starts a [RunTracker] on today's planned run, mirrors its session for
/// the screen once per second and on every fix, plays a cue for every run
/// event and stores the finished run with a link to the training log.
///
/// Fixes and ticks share the tracker's wall clock (EIS-85). The run is
/// stopped and the location service ends when the view model is disposed.
@riverpod
class LiveRunViewModel extends _$LiveRunViewModel {
  /// Below this distance a finished run is stored but does not count as
  /// today's planned run: it was most likely started by accident. Same
  /// 10 m the session uses before it reports an average pace.
  static const minLoggedMeters = 10.0;

  RunTracker? _tracker;
  StreamSubscription<RunSession>? _subscription;
  RunSession? _handled;
  bool _finishCuePlayed = false;

  /// Whole kilometres done so far.
  int _kilometres = 0;
  int? _trainingSessionId;

  @override
  LiveRunState build() {
    ref.onDispose(() {
      unawaited(_subscription?.cancel());
      unawaited(_tracker?.dispose());
    });
    final run = ref.read(todayViewModelProvider).value?.plan.runWalk;
    final plan = run?.toIntervalPlan();
    return LiveRunState(
      stage: LiveRunStage.ready,
      session: RunSession.idle(plan: plan),
      now: DateTime.now(),
      plannedRun: run != null,
    );
  }

  /// Starts the run. Call it with the app in the foreground and the
  /// location permission granted (`ensureLocationForRun`).
  Future<void> start(RunNotificationText notification) async {
    if (state.stage != LiveRunStage.ready) return;
    // Loaded now, so the first cue never waits for the settings.
    await ref.read(cueSettingsViewModelProvider.future);
    if (!ref.mounted || state.stage != LiveRunStage.ready) return;

    final tracker = ref.read(runTrackerFactoryProvider)(
      notification: notification,
      plan: state.session.plan,
    );
    _tracker = tracker;
    // Subscribed before start: start() emits the first block's event.
    _subscription = tracker.sessions.listen(_onSession);
    state = state.copyWith(stage: LiveRunStage.active);
    tracker.start();
    // Without a plan no block starts, so the go is said here.
    if (state.session.plan.isEmpty) _playCue(Cue.run);
  }

  /// One step of the countdown before [start].
  Future<void> count() async {
    await ref.read(cueSettingsViewModelProvider.future);
    if (ref.mounted) _playCue(Cue.count);
  }

  void pause() => _tracker?.pause();

  void resume() => _tracker?.resume();

  /// Ends the run, links it to the training log and stores it.
  Future<void> finish() async {
    final tracker = _tracker;
    if (tracker == null || state.stage != LiveRunStage.active) return;
    state = state.copyWith(stage: LiveRunStage.saving);
    if (!_finishCuePlayed) {
      _finishCuePlayed = true;
      _playCue(Cue.finish);
    }
    // A start by accident (no distance) is stored but does not mark the
    // planned run done.
    if (state.session.distanceMeters >= minLoggedMeters) {
      _trainingSessionId = await _logInTrainingLog();
    }
    try {
      final id = await tracker.finish(trainingSessionId: _trainingSessionId);
      if (!ref.mounted) return;
      state = state.copyWith(
        stage: LiveRunStage.finished,
        session: tracker.session,
        runId: id,
      );
      ref.invalidate(runHistoryProvider);
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(
        stage: LiveRunStage.finished,
        session: tracker.session,
        saveFailed: true,
      );
    }
  }

  /// Stores the finished run again after a failure.
  Future<void> retrySave() async {
    if (!state.saveFailed) return;
    try {
      final id = await ref
          .read(runRepositoryProvider)
          .saveFinished(state.session, trainingSessionId: _trainingSessionId);
      if (!ref.mounted) return;
      state = state.copyWith(saveFailed: false, runId: id);
      ref.invalidate(runHistoryProvider);
    } on Object {
      // Stays failed; the screen still offers the retry.
    }
  }

  /// Marks today's planned run done and returns the id of its training
  /// session, so the stored run links to the log. Null when the run is not
  /// the planned run or the log could not be written: the run is stored
  /// anyway.
  Future<int?> _logInTrainingLog() async {
    if (!state.plannedRun) return null;
    try {
      final today = ref.read(todayViewModelProvider.notifier);
      await today.setRunDone(done: true);
      final id = ref.read(todayViewModelProvider).value?.runLog?.id;
      return id != null && id > 0 ? id : null;
    } on Object {
      return null;
    }
  }

  void _onSession(RunSession session) {
    final tracker = _tracker;
    if (tracker == null || !ref.mounted) return;
    // The tracker re-emits the same session after a stream error; its
    // events were handled already.
    if (!identical(session, _handled)) {
      _handled = session;
      for (final event in session.events) {
        final cue = cueForRunEvent(event);
        if (cue == null) continue;
        if (cue == Cue.finish) _finishCuePlayed = true;
        _playCue(cue);
      }
      _countKilometres(session);
    }
    state = state.copyWith(
      session: session,
      now: tracker.now,
      locationLost: tracker.error != null,
    );
  }

  /// A cue for every whole kilometre, only on runs without switches between
  /// running and walking: there it would be one signal too many.
  void _countKilometres(RunSession session) {
    final done = session.distanceMeters ~/ 1000;
    if (done <= _kilometres) return;
    _kilometres = done;
    final blocks = session.plan.segments.where((s) => s.phase == RunPhase.run);
    if (blocks.length > 1 || session.events.isNotEmpty) return;
    _playCue(Cue.kilometre);
  }

  void _playCue(Cue cue) {
    final settings =
        ref.read(cueSettingsViewModelProvider).value ?? const CueSettings();
    unawaited(ref.read(cueServiceProvider).play(cue, settings));
  }
}
