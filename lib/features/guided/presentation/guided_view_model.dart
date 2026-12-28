import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/platform/screen_awake.dart';
import '../../cues/data/cue_providers.dart';
import '../../cues/domain/cue.dart';
import '../../cues/presentation/cue_settings_view_model.dart';
import '../../exercises/data/exercise_catalog_provider.dart';
import '../../exercises/domain/exercise.dart' show ExerciseCatalog;
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/domain/morning_routine.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/plan_week.dart';
import '../../plan/domain/run_walk_plan.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/domain/training_session.dart';
import '../../plan/presentation/today_view_model.dart';
import '../domain/guided_plan.dart';
import '../domain/guided_session.dart';
import '../domain/guided_source.dart';

part 'guided_view_model.g.dart';

/// The wall clock of a guided training. Tests replace it.
@riverpod
DateTime Function() guidedClock(Ref ref) => DateTime.now;

/// What the guided training screen shows. Immutable.
final class GuidedState {
  const GuidedState({
    required this.session,
    required this.catalog,
    required this.ticksPlan,
    this.started = false,
    this.saving = false,
    this.saveFailed = false,
    this.sessionId,
  });

  final GuidedSession session;

  /// Names and technique cues of the exercises.
  final ExerciseCatalog catalog;

  /// Whether finished exercises are ticked in today's morning routine.
  final bool ticksPlan;

  /// False on the overview before the start.
  final bool started;

  /// The finished training is being stored.
  final bool saving;
  final bool saveFailed;

  /// The stored session of a training of its own, for the log. Null when
  /// nothing was stored.
  final int? sessionId;

  GuidedState copyWith({
    GuidedSession? session,
    bool? started,
    bool? saving,
    bool? saveFailed,
    int? sessionId,
  }) => GuidedState(
    session: session ?? this.session,
    catalog: catalog,
    ticksPlan: ticksPlan,
    started: started ?? this.started,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
    sessionId: sessionId ?? this.sessionId,
  );
}

/// ViewModel of a guided training (EIS-21): runs the steps against the
/// clock, plays a cue on every switch and stores what was done.
///
/// The screen stays on while it runs. It does not run in the background:
/// the screen pauses it when the app is left.
@riverpod
class GuidedViewModel extends _$GuidedViewModel {
  static const _tick = Duration(milliseconds: 200);

  Timer? _timer;
  DateTime? _lastTick;

  /// The exact session. [state] only follows when something visible
  /// changed, so the screen rebuilds once per second and not per tick.
  GuidedSession? _session;

  /// Exercises already ticked in the plan by this training.
  final Set<int> _ticked = {};

  @override
  Future<GuidedState> build(GuidedSource source) async {
    final awake = ref.watch(screenAwakeProvider);
    ref.onDispose(() {
      _timer?.cancel();
      unawaited(awake.keepOn(on: false));
    });
    // Kept alive but not watched: ticking an exercise changes today, and
    // that must not restart the training.
    ref.listen(todayViewModelProvider, (_, _) {});
    final catalog = await ref.watch(exerciseCatalogProvider.future);
    final today = await ref.read(todayViewModelProvider.future);

    final exercises = switch (source.kind) {
      GuidedKind.routine => [
        ...(today.plan.morningRoutine ?? _routineOfWeek(today)).exercises.map(
          GuidedExercise.fromDose,
        ),
      ],
      GuidedKind.followUp => [
        ...?today.plan.runWalk?.followUpExercises.map(GuidedExercise.fromDose),
      ],
      GuidedKind.strength => [
        ...runnerStrengthExercises.map(GuidedExercise.fromDose),
      ],
      GuidedKind.exercise => [
        if (catalog.byId(source.exerciseId!) case final exercise?)
          GuidedExercise.fromLibrary(exercise),
      ],
    };
    final session = GuidedSession(GuidedPlan(exercises));
    _session = session;
    return GuidedState(
      session: session,
      catalog: catalog,
      ticksPlan:
          source.kind == GuidedKind.routine &&
          today.plan.morningRoutine != null,
    );
  }

  /// The routine of the current level, for a day that has none planned.
  MorningRoutine _routineOfWeek(DayState today) => morningRoutine(
    planWeekIndex(
      PlanDate.fromLocal(today.date),
      week1Monday: ref.read(planSettingsProvider).week1Monday,
    ),
  );

  /// Leaves the overview and starts the countdown to the first exercise.
  Future<void> start() async {
    final current = state.value;
    if (current == null || current.started) return;
    // Loaded now, so the first cue never waits for the settings.
    await ref.read(cueSettingsViewModelProvider.future);
    if (!ref.mounted || (state.value?.started ?? true)) return;
    state = AsyncData(current.copyWith(started: true));
    resume();
  }

  void resume() {
    final session = _session;
    if (session == null || session.isFinished || session.isRunning) return;
    unawaited(ref.read(screenAwakeProvider).keepOn(on: true));
    _lastTick = ref.read(guidedClockProvider)();
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (_) => _onTick());
    _show(session.start());
  }

  void pause() {
    final session = _session;
    if (session == null || !session.isRunning) return;
    _onTick();
    _timer?.cancel();
    unawaited(ref.read(screenAwakeProvider).keepOn(on: false));
    _show(_session!.pause());
  }

  void next() => _jump((session) => session.next());

  void back() => _jump((session) => session.back());

  /// Ends the training early. What was done so far counts.
  void finish() => _jump((session) => session.finish());

  /// Stores the finished training again after a failure.
  Future<void> retrySave() async {
    if (state.value?.saveFailed ?? false) await _store();
  }

  /// Saves how the stored session went. Returns false when that failed.
  Future<bool> saveLog(TrainingLog log) async {
    final id = state.value?.sessionId;
    if (id == null) return false;
    return ref
        .read(todayViewModelProvider.notifier)
        .saveSessionLog(id, log);
  }

  void _jump(GuidedSession Function(GuidedSession session) change) {
    final session = _session;
    if (session == null || !(state.value?.started ?? false)) return;
    _lastTick = ref.read(guidedClockProvider)();
    _show(change(session));
  }

  void _onTick() {
    final session = _session;
    final last = _lastTick;
    if (session == null || last == null || !session.isRunning) return;
    final now = ref.read(guidedClockProvider)();
    _lastTick = now;
    _show(session.advance(now.difference(last)));
  }

  void _show(GuidedSession session) {
    final before = _session!;
    _session = session;
    final current = state.value;
    if (current == null) return;

    if (session.isFinished && !before.isFinished) {
      _timer?.cancel();
      unawaited(ref.read(screenAwakeProvider).keepOn(on: false));
      _playCue(Cue.finish);
    } else if (session.index != before.index) {
      _playCue(session.step.isWork ? Cue.run : Cue.walk);
    }
    if (current.ticksPlan) _tickExercises(session);

    final shown = current.session;
    if (session.index != shown.index ||
        session.isRunning != shown.isRunning ||
        session.isFinished != shown.isFinished ||
        session.inStep.inSeconds != shown.inStep.inSeconds) {
      state = AsyncData(current.copyWith(session: session));
    }
    if (session.isFinished && !before.isFinished) unawaited(_store());
  }

  /// Ticks every finished exercise at once, so leaving early loses nothing.
  void _tickExercises(GuidedSession session) {
    final today = ref.read(todayViewModelProvider.notifier);
    for (final index in session.completedExercises) {
      final exercise = session.plan.exercises[index].dose?.exercise;
      if (exercise == null || !_ticked.add(index)) continue;
      unawaited(today.setExerciseChecked(exercise, checked: true));
    }
  }

  /// Stores a training that is not part of the plan as a session of today,
  /// once at least one exercise is done.
  Future<void> _store() async {
    final current = state.value;
    final session = _session;
    if (current == null || session == null) return;
    final (kind, title) = switch (source.kind) {
      GuidedKind.strength => (SessionKind.strength, 'runner strength'),
      GuidedKind.routine when !current.ticksPlan => (
        SessionKind.mobility,
        'morning routine',
      ),
      _ => (null, ''),
    };
    if (kind == null || session.completedExercises.isEmpty) return;
    state = AsyncData(current.copyWith(saving: true, saveFailed: false));
    final id = await ref
        .read(todayViewModelProvider.notifier)
        .addCompletedSession(
          kind: kind,
          title: title,
          minutes: (session.active.inSeconds / 60).ceil(),
        );
    if (!ref.mounted) return;
    state = AsyncData(
      state.requireValue.copyWith(
        saving: false,
        saveFailed: id == null,
        sessionId: id,
      ),
    );
  }

  void _playCue(Cue cue) {
    final settings =
        ref.read(cueSettingsViewModelProvider).value ?? const CueSettings();
    unawaited(ref.read(cueServiceProvider).play(cue, settings));
  }
}
