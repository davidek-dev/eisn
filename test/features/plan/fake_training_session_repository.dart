import 'dart:async';

import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';

/// In-memory stand-in for widget tests, so they never open a real database.
class FakeTrainingSessionRepository implements TrainingSessionRepository {
  FakeTrainingSessionRepository({this.sessions = const [], this.error});

  /// What the next load returns. Tests may swap it between loads.
  List<TrainingSession> sessions;

  /// When set, loads throw it. Tests may set it between loads.
  Object? error;

  /// When set, loads wait until it completes, so tests can see the screen
  /// in the middle of a reload.
  Completer<void>? gate;

  /// When set, writes wait until it completes, so tests can see the
  /// optimistic state before the write is done.
  Completer<void>? writeGate;

  /// When set, writes throw it.
  Object? writeError;

  int _nextId = 100;

  @override
  Future<List<TrainingSession>> sessionsOn(DateTime day) async {
    if (gate case final gate?) await gate.future;
    if (error case final error?) throw error;
    return sessions;
  }

  @override
  Future<List<TrainingSession>> sessionsBetween(
    DateTime start,
    DateTime end,
  ) async {
    if (gate case final gate?) await gate.future;
    if (error case final error?) throw error;
    return [
      for (final s in sessions)
        if (!s.scheduledAt.isBefore(start) && s.scheduledAt.isBefore(end)) s,
    ];
  }

  @override
  Future<int> add({
    required DateTime scheduledAt,
    required SessionKind kind,
    required String title,
    int? plannedMinutes,
    DateTime? completedAt,
  }) async {
    await _write();
    final id = _nextId++;
    sessions = [
      ...sessions,
      TrainingSession(
        id: id,
        scheduledAt: scheduledAt,
        kind: kind,
        title: title,
        plannedMinutes: plannedMinutes,
        completedAt: completedAt,
      ),
    ];
    return id;
  }

  @override
  Future<void> markCompleted(int id, DateTime at) async {
    await _write();
    _update(id, at);
  }

  @override
  Future<void> markOpen(int id) async {
    await _write();
    _update(id, null);
  }

  Future<void> _write() async {
    if (writeGate case final gate?) await gate.future;
    if (writeError case final error?) throw error;
  }

  void _update(int id, DateTime? at) {
    sessions = [
      for (final s in sessions)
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
    ];
  }
}

/// In-memory morning routine ticks for widget tests.
class FakeMorningRoutineRepository implements MorningRoutineRepository {
  FakeMorningRoutineRepository([Set<Exercise>? checked])
    : checked = {...?checked};

  final Set<Exercise> checked;

  /// When set, writes throw it.
  Object? writeError;

  @override
  Future<Set<Exercise>> checkedOn(DateTime day) async => {...checked};

  /// The fake keeps one set of ticks for every day, so it reports none by
  /// day unless a test sets them.
  Map<PlanDate, Set<Exercise>> checkedByDay = const {};

  @override
  Future<Map<PlanDate, Set<Exercise>>> checkedBetween(
    DateTime start,
    DateTime end,
  ) async => checkedByDay;

  @override
  Future<void> setChecked(
    DateTime day,
    Exercise exercise, {
    required bool checked,
  }) async {
    if (writeError case final error?) throw error;
    if (checked) {
      this.checked.add(exercise);
    } else {
      this.checked.remove(exercise);
    }
  }
}

/// In-memory training logs for widget tests.
class FakeTrainingLogRepository implements TrainingLogRepository {
  FakeTrainingLogRepository([
    Map<int, TrainingLog>? logs,
    Set<PlanDate>? skipped,
  ]) : logs = {...?logs},
       skipped = {...?skipped};

  final Map<int, TrainingLog> logs;

  /// What [skippedRunDates] returns. Tests set it, the fake does not know
  /// the dates of sessions.
  final Set<PlanDate> skipped;

  /// When set, writes throw it.
  Object? writeError;

  @override
  Future<Map<int, TrainingLog>> logsFor(Iterable<int> sessionIds) async => {
    for (final id in sessionIds) id: ?logs[id],
  };

  @override
  Future<Set<PlanDate>> skippedRunDates() async => {...skipped};

  @override
  Future<void> save(int sessionId, TrainingLog log) async {
    if (writeError case final error?) throw error;
    logs[sessionId] = log;
  }
}
