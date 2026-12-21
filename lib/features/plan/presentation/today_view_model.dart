import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/morning_routine_repository.dart';
import '../data/plan_settings_provider.dart';
import '../data/training_log_repository.dart';
import '../data/training_session_repository.dart';
import '../domain/day_plan.dart';
import '../domain/exercise_dose.dart';
import '../domain/plan_date.dart';
import '../domain/run_walk_plan.dart';
import '../domain/training_log.dart';
import '../domain/training_session.dart';

part 'today_view_model.g.dart';

/// What the today view shows. Immutable.
final class TodayState {
  const TodayState({
    required this.date,
    required this.plan,
    required this.sessions,
    required this.checkedExercises,
    this.logs = const {},
  });

  /// Midnight at the start of today.
  final DateTime date;

  /// What the plan engine prescribes for today.
  final DayPlan plan;

  /// Sessions stored for today, planned runs that were logged and any
  /// other sessions.
  final List<TrainingSession> sessions;

  /// Exercises of the morning routine ticked today.
  final Set<Exercise> checkedExercises;

  /// What was logged after today's sessions, by session id.
  final Map<int, TrainingLog> logs;

  bool get isRestDay => plan.isRestDay;

  /// The stored session that logs today's planned run, if any.
  TrainingSession? get runLog =>
      sessions.where((s) => s.kind == SessionKind.run).firstOrNull;

  /// Whether today's planned run is logged as done.
  bool get isRunDone => runLog?.isCompleted ?? false;

  /// What was logged after today's planned run, if anything.
  TrainingLog? get runLogEntry {
    final run = runLog;
    return run == null ? null : logs[run.id];
  }

  /// Whether today's planned run was skipped: logged as skipped and not
  /// done. Ticking the run done afterwards wins over an older skip.
  bool get isRunSkipped =>
      !isRunDone && runLogEntry?.outcome == LogOutcome.skipped;

  /// The stored session of a guided morning routine, if one was finished.
  TrainingSession? get routineSession => sessions
      .where(
        (s) => s.kind == SessionKind.mobility && s.title == routineLogTitle,
      )
      .firstOrNull;

  /// Stored sessions other than the planned run and the morning routine,
  /// which show with their own sections.
  List<TrainingSession> get otherSessions => sessions
      .where((s) => s != runLog && s != routineSession)
      .toList(growable: false);

  TodayState _copyWith({
    List<TrainingSession>? sessions,
    Set<Exercise>? checkedExercises,
    Map<int, TrainingLog>? logs,
    DayPlan? plan,
  }) => TodayState(
    date: date,
    plan: plan ?? this.plan,
    sessions: sessions ?? this.sessions,
    checkedExercises: checkedExercises ?? this.checkedExercises,
    logs: logs ?? this.logs,
  );
}

/// Title stored with a logged run. The screen shows its own localized title
/// for the planned run, this is only the row's name in the database.
String runLogTitle(RunWalkKind kind) => switch (kind) {
  RunWalkKind.main => 'main run',
  RunWalkKind.easy => 'easy run',
};

/// Title stored with a guided morning routine session (EIS-21). The
/// screen shows the routine in its own section.
const String routineLogTitle = 'morning routine';

/// Title stored with a guided stretching session after a main run.
const String stretchingLogTitle = 'stretching';

/// Title stored with a guided strength session after a run (EIS-21).
const String strengthLogTitle = 'runner strength';

/// ViewModel of the today view: the date, the plan for it and what was
/// done so far.
///
/// Rebuilds only when the calendar day or the plan settings change, and
/// moves to the next day by itself at local midnight while the view stays
/// open. While it reloads the previous state stays available, so the
/// screen never blanks.
///
/// Taps are optimistic: the state changes at once and the database write
/// follows, one write after the other. A failed write reloads the state
/// from the database.
@riverpod
class TodayViewModel extends _$TodayViewModel {
  /// The writes run in order, so a quick second tap cannot overtake the
  /// first.
  Future<void> _writes = Future.value();

  @override
  Future<TodayState> build() async {
    final date = ref.watch(nowProvider.select(startOfDay));
    final settings = ref.watch(planSettingsProvider);

    final untilMidnight = nextMidnight(date).difference(ref.read(nowProvider));
    final midnight = Timer(untilMidnight, _reload);
    ref.onDispose(midnight.cancel);

    final (sessions, checked) = await (
      ref.watch(trainingSessionRepositoryProvider).sessionsOn(date),
      ref.watch(morningRoutineRepositoryProvider).checkedOn(date),
    ).wait;
    final logs = await ref
        .watch(trainingLogRepositoryProvider)
        .logsFor(sessions.map((s) => s.id));
    // Read, not watched: saving a log refreshes the plan in place, see
    // _skippedChanged, without reloading the view.
    final skipped = await ref.read(skippedRunDatesProvider.future);
    return TodayState(
      date: date,
      plan: dayPlanFor(PlanDate.fromLocal(date), settings, skipped: skipped),
      sessions: sessions,
      checkedExercises: checked,
      logs: logs,
    );
  }

  /// Reads the clock again and reloads, for example after a new session was
  /// added.
  Future<void> refresh() async {
    _reload();
    await future;
  }

  /// Reads the clock again and reloads only if the calendar day changed,
  /// for example when the app comes back to the foreground.
  ///
  /// Never throws: a failed load is already in [state] for the view to
  /// show, and callers such as the resume listener do not await this.
  Future<void> checkForNewDay() async {
    ref.invalidate(nowProvider);
    ref.read(nowProvider);
    try {
      await future;
    } on Object {
      // Shown through the error state; nothing more to do here.
    }
  }

  /// Logs today's planned run as done or open again.
  Future<void> setRunDone({required bool done}) async {
    final current = state.value;
    final run = current?.plan.runWalk;
    if (current == null || run == null) return;
    final at = ref.read(nowProvider);
    final existing = current.runLog;

    if (existing != null) {
      _setCompletion(existing.id, done ? at : null);
      // A log that says the opposite is brought in step, so the stored
      // outcome never disagrees with the session.
      final stale = current.logs[existing.id];
      final synced = stale != null && stale.isDone != done
          ? stale.withOutcome(done ? LogOutcome.done : LogOutcome.skipped)
          : null;
      if (synced != null) _setLog(existing.id, synced);
      return _enqueue(current.date, (repository) async {
        final id = _runLogId(current.date) ?? existing.id;
        done
            ? await repository.markCompleted(id, at)
            : await repository.markOpen(id);
        if (synced != null) {
          await ref.read(trainingLogRepositoryProvider).save(id, synced);
        }
        await _skippedChanged();
      });
    }
    if (!done) return;
    // No row yet: show a done row now, store it, then swap in the real id.
    final placeholder = TrainingSession(
      id: _placeholderId,
      scheduledAt: current.date,
      kind: SessionKind.run,
      title: runLogTitle(run.kind),
      plannedMinutes: run.totalMinutes,
      completedAt: at,
    );
    state = AsyncData(
      current._copyWith(sessions: [placeholder, ...current.sessions]),
    );
    return _enqueue(current.date, (repository) async {
      final id = await repository.add(
        scheduledAt: current.date,
        kind: SessionKind.run,
        title: placeholder.title,
        plannedMinutes: placeholder.plannedMinutes,
        completedAt: at,
      );
      _replaceId(_placeholderId, id);
    });
  }

  /// Saves what the user wrote down after today's planned run.
  ///
  /// A done log marks the run done, a skipped log marks it open. A run
  /// that has no row yet gets one. Returns false when a write failed; the
  /// day is then read from the database again and the log is gone.
  Future<bool> saveRunLog(TrainingLog log) async {
    final current = state.value;
    final run = current?.plan.runWalk;
    if (current == null || run == null) return true;
    final at = ref.read(nowProvider);
    final done = log.isDone;
    final existing = current.runLog;

    if (existing != null) {
      _setCompletion(existing.id, done ? at : null);
      _setLog(existing.id, log);
      return _enqueueLog(current.date, (repository, saveLog) async {
        final id = _runLogId(current.date) ?? existing.id;
        done
            ? await repository.markCompleted(id, at)
            : await repository.markOpen(id);
        await saveLog(id, log);
        await _skippedChanged();
      });
    }
    final placeholder = TrainingSession(
      id: _placeholderId,
      scheduledAt: current.date,
      kind: SessionKind.run,
      title: runLogTitle(run.kind),
      plannedMinutes: run.totalMinutes,
      completedAt: done ? at : null,
    );
    state = AsyncData(
      current._copyWith(
        sessions: [placeholder, ...current.sessions],
        logs: {...current.logs, _placeholderId: log},
      ),
    );
    return _enqueueLog(current.date, (repository, saveLog) async {
      final id = await repository.add(
        scheduledAt: current.date,
        kind: SessionKind.run,
        title: placeholder.title,
        plannedMinutes: placeholder.plannedMinutes,
        completedAt: placeholder.completedAt,
      );
      _replaceId(_placeholderId, id);
      await saveLog(id, log);
      await _skippedChanged();
    });
  }

  /// Saves what the user wrote down after a stored session other than the
  /// planned run. Like [saveRunLog], a done log marks the session done and a
  /// skipped log marks it open. Returns false when a write failed.
  Future<bool> saveSessionLog(int id, TrainingLog log) async {
    final current = state.value;
    if (current == null) return true;
    final at = ref.read(nowProvider);
    final done = log.isDone;
    _setCompletion(id, done ? at : null);
    _setLog(id, log);
    return _enqueueLog(current.date, (repository, saveLog) async {
      done
          ? await repository.markCompleted(id, at)
          : await repository.markOpen(id);
      await saveLog(id, log);
    });
  }

  /// Saves a finished guided session (EIS-21): the session row of [kind]
  /// and [title] for today (created when there is none, so a second run of
  /// the same session never adds a second row), its [log], and a tick for
  /// every exercise in [completed]. A done log marks the session done.
  /// Returns false when a write failed.
  Future<bool> saveGuidedSession({
    required SessionKind kind,
    required String title,
    required TrainingLog log,
    int? plannedMinutes,
    Set<Exercise> completed = const {},
  }) async {
    final current = state.value;
    if (current == null) return true;
    final at = ref.read(nowProvider);
    final done = log.isDone;
    final existing = current.sessions
        .where((s) => s.kind == kind && s.title == title)
        .firstOrNull;

    final bool saved;
    if (existing != null) {
      _setCompletion(existing.id, done ? at : null);
      _setLog(existing.id, log);
      saved = await _enqueueLog(current.date, (repository, saveLog) async {
        done
            ? await repository.markCompleted(existing.id, at)
            : await repository.markOpen(existing.id);
        await saveLog(existing.id, log);
      });
    } else {
      final placeholder = TrainingSession(
        id: _guidedPlaceholderId,
        scheduledAt: current.date,
        kind: kind,
        title: title,
        plannedMinutes: plannedMinutes,
        completedAt: done ? at : null,
      );
      state = AsyncData(
        current._copyWith(
          sessions: [...current.sessions, placeholder],
          logs: {...current.logs, _guidedPlaceholderId: log},
        ),
      );
      saved = await _enqueueLog(current.date, (repository, saveLog) async {
        final id = await repository.add(
          scheduledAt: current.date,
          kind: kind,
          title: title,
          plannedMinutes: plannedMinutes,
          completedAt: placeholder.completedAt,
        );
        _replaceId(_guidedPlaceholderId, id);
        await saveLog(id, log);
      });
    }
    for (final exercise in completed) {
      if (!(state.value?.checkedExercises.contains(exercise) ?? false)) {
        await setExerciseChecked(exercise, checked: true);
      }
    }
    return saved;
  }

  /// Marks a stored session other than the planned run as done or open.
  Future<void> setSessionDone(int id, {required bool done}) async {
    final current = state.value;
    if (current == null) return;
    final at = ref.read(nowProvider);
    _setCompletion(id, done ? at : null);
    // A log that says the opposite is brought in step, so the stored
    // outcome never disagrees with the session.
    final stale = current.logs[id];
    final synced = stale != null && stale.isDone != done
        ? stale.withOutcome(done ? LogOutcome.done : LogOutcome.skipped)
        : null;
    if (synced != null) _setLog(id, synced);
    return _enqueue(current.date, (repository) async {
      done
          ? await repository.markCompleted(id, at)
          : await repository.markOpen(id);
      if (synced != null) {
        await ref.read(trainingLogRepositoryProvider).save(id, synced);
      }
    });
  }

  /// Ticks or unticks one exercise of today's morning routine.
  Future<void> setExerciseChecked(
    Exercise exercise, {
    required bool checked,
  }) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current._copyWith(
        checkedExercises: {
          for (final e in current.checkedExercises)
            if (e != exercise) e,
          if (checked) exercise,
        },
      ),
    );
    final previous = _writes;
    _writes = previous.then((_) async {
      if (!ref.mounted) return;
      try {
        await ref
            .read(morningRoutineRepositoryProvider)
            .setChecked(current.date, exercise, checked: checked);
      } on Object {
        _reloadFromDatabase();
      }
    });
    return _writes;
  }

  static const _placeholderId = -1;
  static const _guidedPlaceholderId = -2;

  int? _runLogId(DateTime date) {
    final current = state.value;
    if (current == null || current.date != date) return null;
    return current.runLog?.id;
  }

  void _setCompletion(int id, DateTime? at) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current._copyWith(
        sessions: [
          for (final s in current.sessions)
            if (s.id == id)
              TrainingSession(
                id: s.id,
                scheduledAt: s.scheduledAt,
                kind: s.kind,
                title: s.title,
                plannedMinutes: s.plannedMinutes,
                completedAt: at,
              )
            else
              s,
        ],
      ),
    );
  }

  void _setLog(int sessionId, TrainingLog log) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current._copyWith(logs: {...current.logs, sessionId: log}),
    );
  }

  void _replaceId(int from, int to) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current._copyWith(
        logs: {
          for (final MapEntry(:key, :value) in current.logs.entries)
            key == from ? to : key: value,
        },
        sessions: [
          for (final s in current.sessions)
            if (s.id == from)
              TrainingSession(
                id: to,
                scheduledAt: s.scheduledAt,
                kind: s.kind,
                title: s.title,
                plannedMinutes: s.plannedMinutes,
                completedAt: s.completedAt,
              )
            else
              s,
        ],
      ),
    );
  }

  Future<void> _enqueue(
    DateTime date,
    Future<void> Function(TrainingSessionRepository repository) write,
  ) {
    final previous = _writes;
    return _writes = previous.then((_) async {
      if (!ref.mounted || state.value?.date != date) return;
      try {
        await write(ref.read(trainingSessionRepositoryProvider));
      } on Object {
        _reloadFromDatabase();
      }
    });
  }

  /// The log of a run was saved: the plan adapts after skipped runs, so the
  /// skipped days are read again (EIS-66).
  Future<void> _skippedChanged() async {
    ref.invalidate(skippedRunDatesProvider);
    final skipped = await ref.read(skippedRunDatesProvider.future);
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(
      current._copyWith(
        plan: dayPlanFor(
          PlanDate.fromLocal(current.date),
          ref.read(planSettingsProvider),
          skipped: skipped,
        ),
      ),
    );
  }

  /// Like [_enqueue] for writes that also store a log. Resolves to false
  /// when any write failed, so the view can tell the user.
  Future<bool> _enqueueLog(
    DateTime date,
    Future<void> Function(
      TrainingSessionRepository repository,
      Future<void> Function(int sessionId, TrainingLog log) saveLog,
    )
    write,
  ) async {
    // Stays true when _enqueue drops the write (unmounted, or the day changed).
    var failed = true;
    await _enqueue(date, (repository) async {
      try {
        await write(
          repository,
          (id, log) => ref.read(trainingLogRepositoryProvider).save(id, log),
        );
        failed = false;
      } on Object {
        failed = true;
        rethrow;
      }
    });
    return !failed;
  }

  /// A write failed: drop the optimistic change by reading the database.
  void _reloadFromDatabase() {
    if (ref.mounted) ref.invalidateSelf();
  }

  void _reload() {
    ref.invalidate(nowProvider);
    ref.invalidateSelf();
  }
}
