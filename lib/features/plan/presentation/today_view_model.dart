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
import 'week_view_model.dart';

part 'today_view_model.g.dart';

/// Where a shown day lies relative to today.
enum DayRelation {
  /// Can still be logged, ticked and skipped.
  past,
  today,

  /// Look only: nothing can be logged before the day has come.
  upcoming,
}

/// What the day view shows: today or any other day. Immutable.
final class DayState {
  const DayState({
    required this.date,
    required this.plan,
    required this.sessions,
    required this.checkedExercises,
    this.logs = const {},
    this.relation = DayRelation.today,
  });

  /// Midnight at the start of the day.
  final DateTime date;

  /// Whether the day is today, over or still to come.
  final DayRelation relation;

  /// What the plan engine prescribes for the day.
  final DayPlan plan;

  /// Sessions stored for the day, planned runs that were logged and any
  /// other sessions.
  final List<TrainingSession> sessions;

  /// Exercises of the morning routine ticked on the day.
  final Set<Exercise> checkedExercises;

  /// What was logged after the day's sessions, by session id.
  final Map<int, TrainingLog> logs;

  bool get isRestDay => plan.isRestDay;

  /// The stored session that logs the planned run of the day: the first run
  /// row, a completed one first. Null when the day has no planned run, so a
  /// run logged before the plan changed shows under [otherSessions] instead
  /// of disappearing (EIS-67). Same rule as `WeekState.runLogOn`.
  TrainingSession? get runLog {
    if (plan.runWalk == null) return null;
    final runs = sessions.where((s) => s.kind == SessionKind.run);
    return runs.where((s) => s.isCompleted).firstOrNull ?? runs.firstOrNull;
  }

  /// Whether the day's planned run is logged as done.
  bool get isRunDone => runLog?.isCompleted ?? false;

  /// What was logged after the planned run, if anything.
  TrainingLog? get runLogEntry {
    final run = runLog;
    return run == null ? null : logs[run.id];
  }

  /// Whether the planned run was skipped: logged as skipped and not
  /// done. Ticking the run done afterwards wins over an older skip.
  bool get isRunSkipped =>
      !isRunDone && runLogEntry?.outcome == LogOutcome.skipped;

  /// Stored sessions other than the planned run.
  List<TrainingSession> get otherSessions =>
      sessions.where((s) => s != runLog).toList(growable: false);

  DayState _copyWith({
    List<TrainingSession>? sessions,
    Set<Exercise>? checkedExercises,
    Map<int, TrainingLog>? logs,
    DayPlan? plan,
  }) => DayState(
    date: date,
    relation: relation,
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

/// The day view of today. It moves to the next day by itself at midnight.
///
/// Everything that is about today (the live run, the guided training, the
/// calendar sync) reads this one. The day view uses it too when today is
/// selected, so there is only one view model per day.
final todayViewModelProvider = dayViewModelProvider(null);

/// ViewModel of the day view: the plan for one day and what was done on it.
/// [day] is null for today, see [todayViewModelProvider].
///
/// Rebuilds only when the calendar day or the plan settings change, and
/// today moves to the next day by itself at local midnight while the view
/// stays open. While it reloads the previous state stays available, so the
/// screen never blanks.
///
/// Taps are optimistic: the state changes at once and the database write
/// follows, one write after the other. A failed write reloads the state
/// from the database. Upcoming days are read only: every write is ignored.
@riverpod
class DayViewModel extends _$DayViewModel {
  /// The writes run in order, so a quick second tap cannot overtake the
  /// first.
  Future<void> _writes = Future.value();

  /// Ids of rows that are not stored yet count down from -1, so a queued
  /// write can name a row before the database gave it its id.
  int _nextPlaceholder = -1;

  /// The database ids of rows that started as a placeholder.
  final Map<int, int> _storedIds = {};

  @override
  Future<DayState> build(PlanDate? day) async {
    final todayDate = ref.watch(nowProvider.select(startOfDay));
    final date = day?.toLocalDateTime() ?? todayDate;
    final settings = ref.watch(planSettingsProvider);
    final sessionRepository = ref.watch(trainingSessionRepositoryProvider);
    final routineRepository = ref.watch(morningRoutineRepositoryProvider);
    final logRepository = ref.watch(trainingLogRepositoryProvider);

    final untilMidnight = nextMidnight(
      todayDate,
    ).difference(ref.read(nowProvider));
    final midnight = Timer(untilMidnight, _reload);
    ref.onDispose(midnight.cancel);

    // A run skipped on another day changes the plan of this one (EIS-66).
    // Listened to, not watched: the plan is refreshed in place, without
    // reloading the view.
    ref.listen(skippedRunDatesProvider, (_, next) {
      if (next.isLoading || state.isLoading) return;
      if (next.value case final skipped?) _applySkipped(skipped);
    });

    while (true) {
      // Read only once every queued write is done, and read again when a
      // tap queued another one in the meantime. Otherwise the result would
      // miss a row that is just being stored and the next tap would store
      // it twice (EIS-67).
      final pending = _writes;
      await pending;
      final (sessions, checked) = await (
        sessionRepository.sessionsOn(date),
        routineRepository.checkedOn(date),
      ).wait;
      final logs = await logRepository.logsFor(sessions.map((s) => s.id));
      final skipped = await ref.read(skippedRunDatesProvider.future);
      if (!identical(pending, _writes)) continue;
      return DayState(
        date: date,
        relation: switch (date.compareTo(todayDate)) {
          < 0 => DayRelation.past,
          0 => DayRelation.today,
          _ => DayRelation.upcoming,
        },
        plan: dayPlanFor(PlanDate.fromLocal(date), settings, skipped: skipped),
        sessions: sessions,
        checkedExercises: checked,
        logs: logs,
      );
    }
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

  /// Logs the planned run as done or open again.
  Future<void> setRunDone({required bool done}) async {
    final current = _editable;
    final run = current?.plan.runWalk;
    if (current == null || run == null) return;
    final at = _completionTime(current);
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
      return _enqueue((repository, saveLog) async {
        final id = _stored(existing.id);
        done
            ? await repository.markCompleted(id, at)
            : await repository.markOpen(id);
        if (synced != null) {
          await saveLog(id, synced);
        }
        await _skippedChanged();
      });
    }
    if (!done) return;
    // No row yet: show a done row now, store it, then swap in the real id.
    final placeholderId = _nextPlaceholder--;
    final placeholder = TrainingSession(
      id: placeholderId,
      scheduledAt: current.date,
      kind: SessionKind.run,
      title: runLogTitle(run.kind),
      plannedMinutes: run.totalMinutes,
      completedAt: at,
    );
    state = AsyncData(
      current._copyWith(sessions: [placeholder, ...current.sessions]),
    );
    return _enqueue((repository, saveLog) async {
      final id = await repository.add(
        scheduledAt: current.date,
        kind: SessionKind.run,
        title: placeholder.title,
        plannedMinutes: placeholder.plannedMinutes,
        completedAt: at,
      );
      _replaceId(placeholderId, id);
    });
  }

  /// Saves what the user wrote down after the planned run.
  ///
  /// A done log marks the run done, a skipped log marks it open. A run
  /// that has no row yet gets one. Returns false when a write failed; the
  /// day is then read from the database again and the log is gone.
  Future<bool> saveRunLog(TrainingLog log) async {
    final current = _editable;
    final run = current?.plan.runWalk;
    if (current == null || run == null) return true;
    final at = _completionTime(current);
    final done = log.isDone;
    final existing = current.runLog;

    if (existing != null) {
      _setCompletion(existing.id, done ? at : null);
      _setLog(existing.id, log);
      return _enqueueLog((repository, saveLog) async {
        final id = _stored(existing.id);
        done
            ? await repository.markCompleted(id, at)
            : await repository.markOpen(id);
        await saveLog(id, log);
        await _skippedChanged();
      });
    }
    final placeholderId = _nextPlaceholder--;
    final placeholder = TrainingSession(
      id: placeholderId,
      scheduledAt: current.date,
      kind: SessionKind.run,
      title: runLogTitle(run.kind),
      plannedMinutes: run.totalMinutes,
      completedAt: done ? at : null,
    );
    state = AsyncData(
      current._copyWith(
        sessions: [placeholder, ...current.sessions],
        logs: {...current.logs, placeholderId: log},
      ),
    );
    return _enqueueLog((repository, saveLog) async {
      final id = await repository.add(
        scheduledAt: current.date,
        kind: SessionKind.run,
        title: placeholder.title,
        plannedMinutes: placeholder.plannedMinutes,
        completedAt: placeholder.completedAt,
      );
      _replaceId(placeholderId, id);
      await saveLog(id, log);
      await _skippedChanged();
    });
  }

  /// Saves what the user wrote down after a stored session other than the
  /// planned run. Like [saveRunLog], a done log marks the session done and a
  /// skipped log marks it open. Returns false when a write failed.
  Future<bool> saveSessionLog(int id, TrainingLog log) async {
    final current = _editable;
    if (current == null) return true;
    final at = _completionTime(current);
    final done = log.isDone;
    _setCompletion(id, done ? at : null);
    _setLog(id, log);
    return _enqueueLog((repository, saveLog) async {
      done
          ? await repository.markCompleted(_stored(id), at)
          : await repository.markOpen(_stored(id));
      await saveLog(_stored(id), log);
    });
  }

  /// Marks a stored session other than the planned run as done or open.
  Future<void> setSessionDone(int id, {required bool done}) async {
    final current = _editable;
    if (current == null) return;
    final at = _completionTime(current);
    _setCompletion(id, done ? at : null);
    // A log that says the opposite is brought in step, so the stored
    // outcome never disagrees with the session.
    final stale = current.logs[id];
    final synced = stale != null && stale.isDone != done
        ? stale.withOutcome(done ? LogOutcome.done : LogOutcome.skipped)
        : null;
    if (synced != null) _setLog(id, synced);
    return _enqueue((repository, saveLog) async {
      done
          ? await repository.markCompleted(_stored(id), at)
          : await repository.markOpen(_stored(id));
      if (synced != null) await saveLog(_stored(id), synced);
    });
  }

  /// Ticks or unticks one exercise of the day's morning routine.
  Future<void> setExerciseChecked(
    Exercise exercise, {
    required bool checked,
  }) async {
    final current = _editable;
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
    final routine = ref.read(morningRoutineRepositoryProvider);
    return _enqueue(
      (_, _) => routine.setChecked(current.date, exercise, checked: checked),
    );
  }

  /// Stores a finished training that is not part of the plan, for example
  /// the runner strength block started from the strength section. Returns
  /// its row id, or null when it could not be stored.
  Future<int?> addCompletedSession({
    required SessionKind kind,
    required String title,
    required int minutes,
  }) async {
    final current = _editable;
    if (current == null) return null;
    final at = _completionTime(current);
    final placeholderId = _nextPlaceholder--;
    state = AsyncData(
      current._copyWith(
        sessions: [
          ...current.sessions,
          TrainingSession(
            id: placeholderId,
            scheduledAt: at,
            kind: kind,
            title: title,
            plannedMinutes: minutes,
            completedAt: at,
          ),
        ],
      ),
    );
    await _enqueue((repository, _) async {
      final id = await repository.add(
        scheduledAt: at,
        kind: kind,
        title: title,
        plannedMinutes: minutes,
        completedAt: at,
      );
      _replaceId(placeholderId, id);
    });
    return _storedIds[placeholderId];
  }

  /// The loaded day when it can be changed; null while nothing is loaded
  /// and on upcoming days.
  DayState? get _editable {
    final current = state.value;
    return current?.relation == DayRelation.upcoming ? null : current;
  }

  /// When a session of the shown day counts as done: now for today, and on
  /// the day itself when a past day is filled in later.
  DateTime _completionTime(DayState current) {
    final now = ref.read(nowProvider);
    final date = current.date;
    return current.relation == DayRelation.past
        ? DateTime(date.year, date.month, date.day, now.hour, now.minute)
        : now;
  }

  /// The database id of the row the state knows as [id].
  int _stored(int id) => _storedIds[id] ?? id;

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
    _storedIds[from] = to;
    if (!ref.mounted) return;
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

  /// Queues [write]. It runs even when the view moved to another day or was
  /// closed in the meantime, so a tap is never lost (EIS-67).
  Future<void> _enqueue(_Write write) {
    // Read now: after the queue the view model may be gone.
    final sessions = ref.read(trainingSessionRepositoryProvider);
    final logs = ref.read(trainingLogRepositoryProvider);
    final alive = ref.keepAlive();
    final previous = _writes;
    return _writes = previous.then((_) async {
      try {
        await write(sessions, logs.save);
        // The week strip, the week view and the month show the new state.
        if (ref.mounted) ref.invalidate(weekViewModelProvider);
      } on Object {
        _reloadFromDatabase();
      } finally {
        alive.close();
      }
    });
  }

  /// The log of a run was saved: the plan adapts after skipped runs, so the
  /// skipped days are read again (EIS-66).
  Future<void> _skippedChanged() async {
    if (!ref.mounted) return;
    ref.invalidate(skippedRunDatesProvider);
    final skipped = await ref.read(skippedRunDatesProvider.future);
    if (ref.mounted) _applySkipped(skipped);
  }

  void _applySkipped(Set<PlanDate> skipped) {
    final current = state.value;
    if (current == null) return;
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

  /// Like [_enqueue], but resolves to false when any write failed, so the
  /// view can tell the user.
  Future<bool> _enqueueLog(_Write write) async {
    var saved = false;
    await _enqueue((repository, saveLog) async {
      await write(repository, saveLog);
      saved = true;
    });
    return saved;
  }

  /// A write failed: drop the optimistic change by reading the database.
  void _reloadFromDatabase() {
    if (ref.mounted) ref.invalidateSelf();
  }

  void _reload() {
    ref.invalidate(nowProvider);
    ref.invalidate(skippedRunDatesProvider);
    ref.invalidateSelf();
  }
}

/// One queued database write of the day view.
typedef _Write =
    Future<void> Function(
      TrainingSessionRepository repository,
      Future<void> Function(int sessionId, TrainingLog log) saveLog,
    );
