import '../../plan/domain/day_plan.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/run_walk_plan.dart';
import '../../plan/domain/training_session.dart';
import 'planned_event.dart';

/// Days of the sync window: the first day and the six days after it.
const int syncWindowDays = 7;

/// Length of a session that has no planned minutes.
const int fallbackSessionMinutes = 45;

/// The events the calendar should hold, from the plan and the stored
/// sessions of the window.
///
/// The window starts on [from] and is [syncWindowDays] days long.
/// [days] are the plans of the window days, [sessions] the stored sessions
/// scheduled in it. A planned run becomes `<date>:run`, a stored session
/// `session:<id>`. Rest days, runs that were logged as done or skipped,
/// completed sessions and sessions outside the window give no event.
/// Planned runs start at [startMinutes] after midnight and last the
/// minutes of the run; a stored session starts at its own time when it has
/// one, else at [startMinutes], and lasts its planned minutes or
/// [fallbackSessionMinutes].
///
/// [runTitle] names a run. [skippedRuns] are the run days logged as
/// skipped. Pure: the same input always gives the same events.
List<PlannedEvent> plannedEventsFor({
  required PlanDate from,
  required List<DayPlan> days,
  required List<TrainingSession> sessions,
  required Set<PlanDate> skippedRuns,
  required int startMinutes,
  required String Function(RunWalkSession run) runTitle,
}) {
  bool inWindow(PlanDate d) {
    final offset = from.daysUntil(d);
    return offset >= 0 && offset < syncWindowDays;
  }

  final events = <PlannedEvent>[];
  for (final day in days.where((d) => inWindow(d.date))) {
    final run = day.runWalk;
    if (run == null || skippedRuns.contains(day.date)) continue;
    final loggedDone = sessions.any(
      (s) =>
          s.kind == SessionKind.run &&
          s.isCompleted &&
          PlanDate.fromLocal(s.scheduledAt) == day.date,
    );
    if (loggedDone) continue;
    final start = day.date.toLocalDateTime(
      hour: startMinutes ~/ 60,
      minute: startMinutes % 60,
    );
    events.add(
      PlannedEvent(
        key: '${day.date}:run',
        title: runTitle(run),
        start: start,
        end: start.add(Duration(minutes: run.totalMinutes)),
      ),
    );
  }

  for (final s in sessions) {
    final date = PlanDate.fromLocal(s.scheduledAt);
    if (s.isCompleted || !inWindow(date)) continue;
    // A stored run logs the planned run of the day, already covered above.
    if (s.kind == SessionKind.run) continue;
    final hasTime = s.scheduledAt.hour != 0 || s.scheduledAt.minute != 0;
    final start = hasTime
        ? s.scheduledAt
        : date.toLocalDateTime(
            hour: startMinutes ~/ 60,
            minute: startMinutes % 60,
          );
    events.add(
      PlannedEvent(
        key: 'session:${s.id}',
        title: s.title,
        start: start,
        end: start.add(
          Duration(minutes: s.plannedMinutes ?? fallbackSessionMinutes),
        ),
      ),
    );
  }

  events.sort((a, b) {
    final byStart = a.start.compareTo(b.start);
    return byStart != 0 ? byStart : a.key.compareTo(b.key);
  });
  return List.unmodifiable(events);
}
