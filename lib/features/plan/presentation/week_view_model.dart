import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/morning_routine_repository.dart';
import '../data/plan_settings_provider.dart';
import '../data/training_log_repository.dart';
import '../data/training_session_repository.dart';
import '../domain/day_mark.dart';
import '../domain/exercise_dose.dart';
import '../domain/plan_date.dart';
import '../domain/training_session.dart';
import '../domain/week_plan.dart';

part 'week_view_model.g.dart';

/// What the week view shows. Immutable.
final class WeekState {
  const WeekState({
    required this.today,
    required this.week,
    required this.sessions,
    this.skipped = const {},
    this.checked = const {},
  });

  /// The calendar day the view was built for.
  final PlanDate today;

  /// What the plan prescribes for the shown week.
  final WeekPlan week;

  /// Stored sessions scheduled in the shown week.
  final List<TrainingSession> sessions;

  /// The days whose planned run was logged as skipped, of the whole plan.
  final Set<PlanDate> skipped;

  /// The ticked exercises of the morning routine by day.
  final Map<PlanDate, Set<Exercise>> checked;

  /// Stored sessions of [day], earliest first.
  List<TrainingSession> sessionsOn(PlanDate day) => [
    for (final s in sessions)
      if (PlanDate.fromLocal(s.scheduledAt) == day) s,
  ];

  /// The stored run that logs the planned run of [day]: the first run
  /// session of the day, a completed one first. Null when the day has no
  /// planned run or no run was stored. Further run sessions of the day
  /// count as other sessions.
  TrainingSession? runLogOn(PlanDate day) {
    if (week.days.where((d) => d.date == day).firstOrNull?.runWalk == null) {
      return null;
    }
    final runs = sessionsOn(day).where((s) => s.kind == SessionKind.run);
    return runs.where((s) => s.isCompleted).firstOrNull ?? runs.firstOrNull;
  }

  /// Whether the planned run of [day] is logged as done.
  bool isRunDone(PlanDate day) => runLogOn(day)?.isCompleted ?? false;

  /// Stored sessions of [day] other than the logged planned run.
  List<TrainingSession> otherSessionsOn(PlanDate day) {
    final run = runLogOn(day);
    return [
      for (final s in sessionsOn(day))
        if (s != run) s,
    ];
  }

  /// The calendar marks of [day], empty for a day outside the week.
  List<DayMark> marksOn(PlanDate day) {
    final plan = week.days.where((d) => d.date == day).firstOrNull;
    if (plan == null) return const [];
    return dayMarks(
      day: plan,
      today: today,
      run: runLogOn(day),
      others: otherSessionsOn(day),
      checked: checked[day] ?? const {},
      skipped: skipped.contains(day),
    );
  }

  /// Minutes planned for the week: the planned runs plus the planned
  /// minutes of every stored session that does not log a planned run.
  int get plannedMinutes =>
      week.plannedMinutes +
      [
        for (final day in week.days) ...otherSessionsOn(day.date),
      ].fold(0, (sum, s) => sum + (s.plannedMinutes ?? 0));

  /// Minutes of completed stored sessions.
  int get doneMinutes => sessions
      .where((s) => s.isCompleted)
      .fold(0, (sum, s) => sum + (s.plannedMinutes ?? 0));

  /// Done over planned, from 0 to 1. Zero when nothing is planned.
  double get progress =>
      plannedMinutes == 0 ? 0 : (doneMinutes / plannedMinutes).clamp(0.0, 1.0);
}

/// ViewModel of the week view for the week [weekOffset] weeks from the
/// current one (0 is this week, -1 the one before).
///
/// Reloads when the calendar day or the plan settings change. Read only:
/// sessions are logged on the day view, which
/// invalidates this provider after a write.
@riverpod
class WeekViewModel extends _$WeekViewModel {
  @override
  Future<WeekState> build(int weekOffset) async {
    final date = ref.watch(nowProvider.select(startOfDay));
    final settings = ref.watch(planSettingsProvider);

    final untilMidnight = nextMidnight(date).difference(ref.read(nowProvider));
    final midnight = Timer(untilMidnight, () {
      ref.invalidate(nowProvider);
      ref.invalidateSelf();
    });
    ref.onDispose(midnight.cancel);

    final today = PlanDate.fromLocal(date);
    final skipped = await ref.watch(skippedRunDatesProvider.future);
    final week = weekPlanFor(
      today.addDays(7 * weekOffset),
      settings,
      skipped: skipped,
    );
    final start = week.monday.toLocalDateTime();
    final end = week.monday.addDays(7).toLocalDateTime();
    final routine = ref.watch(morningRoutineRepositoryProvider);
    final sessions = await ref
        .watch(trainingSessionRepositoryProvider)
        .sessionsBetween(start, end);
    final checked = await routine.checkedBetween(start, end);
    return WeekState(
      today: today,
      week: week,
      sessions: sessions,
      skipped: skipped,
      checked: checked,
    );
  }

  /// Reads the clock and the database again.
  Future<void> refresh() async {
    ref.invalidate(nowProvider);
    ref.invalidateSelf();
    await future;
  }
}
