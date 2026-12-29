/// What the plan prescribes for one calendar day.
///
/// Combines the run/walk plan (`mk.py`, `run_walk_plan.dart`) and the
/// morning routine (`morning_routine.dart`). `mk.py` has no morning
/// routine, so its weekdays come from [morningRoutineDays], a function of
/// the run days. The short Saturday activation of `gen.py` (`mr_short`) is
/// not ported.
library;

import 'morning_routine.dart';
import 'morning_routine_schedule.dart';
import 'plan_changes.dart';
import 'plan_date.dart';
import 'plan_settings.dart';
import 'plan_week.dart';
import 'run_walk_plan.dart';

/// Where a day lies relative to the run/walk plan.
enum PlanPhase {
  /// The day is before [PlanSettings.runWalkStart].
  beforeStart,

  /// The day is inside the plan. It has a run, or it is a rest day.
  active,

  /// The progression tables are used up and the plan has no goal to go on
  /// to, or the goal date has passed.
  ended,
}

/// The plan for one day. Immutable.
final class DayPlan {
  const DayPlan({
    required this.date,
    required this.phase,
    this.runWalk,
    this.morningRoutine,
    this.skip,
  });

  final PlanDate date;
  final PlanPhase phase;

  /// The run of the day, or null on a rest day and outside the plan.
  final RunWalkSession? runWalk;

  /// The morning routine of the day, or null when none is scheduled.
  final MorningRoutine? morningRoutine;

  /// How the plan adapted after the run of this day was skipped, or null
  /// when it was not skipped (EIS-66).
  final SkipAdaptation? skip;

  /// A day inside the plan without a run.
  bool get isRestDay => phase == PlanPhase.active && runWalk == null;
}

/// First and last plan week that schedule a morning routine: the
/// preparation weeks -4 to -1 and main weeks 1 to 29 of `gen.py`.
const int _firstRoutineWeek = -4;
const int _lastRoutineWeek = 29;

/// The plan for [date] under [settings].
///
/// Runs the reference rules from [PlanSettings.runWalkStart] up to [date],
/// so the result matches [generateRunWalkPlan] day by day. Pure: the same
/// input always gives the same plan.
///
/// [skipped] holds the run days the owner skipped; the plan adapts after
/// them, see [generateRunWalkPlan].
///
/// Days the owner moved or made shorter ([PlanSettings.changes]) are applied
/// on top of the rules.
DayPlan dayPlanFor(
  PlanDate date,
  PlanSettings settings, {
  Set<PlanDate> skipped = const {},
}) {
  final changes = settings.changes;
  if (changes.isEmpty) return _ruleDay(date, settings, skipped);
  return _changed(
    date,
    _ruleDay(changes.sourceOf(date), settings, _sources(skipped, changes)),
    changes,
  );
}

/// The rules know a skipped training by the day it was computed for.
Set<PlanDate> _sources(Set<PlanDate> skipped, PlanChanges changes) => {
  for (final day in skipped) changes.sourceOf(day),
};

DayPlan _changed(PlanDate date, DayPlan source, PlanChanges changes) {
  final run = source.runWalk;
  return DayPlan(
    date: date,
    phase: source.phase,
    runWalk: run != null && changes.shorter.contains(date)
        ? shorterRun(run)
        : run,
    morningRoutine: source.morningRoutine,
    skip: source.skip,
  );
}

DayPlan _ruleDay(
  PlanDate date,
  PlanSettings settings,
  Set<PlanDate> skipped,
) {
  final routine = _routineFor(date, settings);

  if (date.isBefore(settings.runWalkStart)) {
    return DayPlan(
      date: date,
      phase: PlanPhase.beforeStart,
      morningRoutine: routine,
    );
  }

  final RunWalkDay day;
  try {
    day = generateRunWalkPlan(
      start: settings.runWalkStart,
      end: date,
      runDays: settings.runDays,
      skipped: skipped,
      extension: settings.extension,
    ).last;
  } on StateError {
    // The tables hold 12 runs; only a goal extends them, and only up to its
    // end date.
    return DayPlan(date: date, phase: PlanPhase.ended, morningRoutine: routine);
  }
  return DayPlan(
    date: date,
    phase: PlanPhase.active,
    runWalk: day.session,
    morningRoutine: routine,
    skip: day.skip,
  );
}

/// The plans for the seven days from [monday] to the following Sunday.
///
/// Equal to calling [dayPlanFor] for each day, but runs the reference
/// rules once for the whole week instead of once per day. Throws
/// [ArgumentError] when [monday] is not a Monday.
List<DayPlan> dayPlansForWeek(
  PlanDate monday,
  PlanSettings settings, {
  Set<PlanDate> skipped = const {},
}) {
  if (monday.weekday != DateTime.monday) {
    throw ArgumentError.value(monday, 'monday', 'not a Monday');
  }
  final changes = settings.changes;
  if (changes.isEmpty) return _ruleWeek(monday, settings, skipped);
  final week = _ruleWeek(monday, settings, _sources(skipped, changes));
  // A move stays inside its week, so every source is one of these days.
  final byDate = {for (final day in week) day.date: day};
  return List.unmodifiable([
    for (final day in week)
      _changed(day.date, byDate[changes.sourceOf(day.date)] ?? day, changes),
  ]);
}

List<DayPlan> _ruleWeek(
  PlanDate monday,
  PlanSettings settings,
  Set<PlanDate> skipped,
) {
  final sunday = monday.addDays(6);
  final Map<PlanDate, RunWalkDay> runs;
  if (sunday.isBefore(settings.runWalkStart)) {
    runs = const {};
  } else {
    try {
      runs = {
        for (final day in generateRunWalkPlan(
          start: settings.runWalkStart,
          end: sunday,
          runDays: settings.runDays,
          skipped: skipped,
          extension: settings.extension,
        ))
          day.date: day,
      };
    } on StateError {
      // The tables ran out inside this week: day by day tells which days
      // still have a run.
      return [
        for (var i = 0; i < 7; i++)
          _ruleDay(monday.addDays(i), settings, skipped),
      ];
    }
  }
  return List.unmodifiable([
    for (var i = 0; i < 7; i++)
      _dayPlan(monday.addDays(i), runs[monday.addDays(i)], settings),
  ]);
}

DayPlan _dayPlan(PlanDate date, RunWalkDay? run, PlanSettings settings) {
  final routine = _routineFor(date, settings);
  if (run == null) {
    return DayPlan(
      date: date,
      phase: PlanPhase.beforeStart,
      morningRoutine: routine,
    );
  }
  return DayPlan(
    date: date,
    phase: PlanPhase.active,
    runWalk: run.session,
    morningRoutine: routine,
    skip: run.skip,
  );
}

MorningRoutine? _routineFor(PlanDate date, PlanSettings settings) {
  if (!morningRoutineDays(settings.runDays).contains(date.weekday)) return null;
  final week = planWeekIndex(date, week1Monday: settings.week1Monday);
  if (week < _firstRoutineWeek || week > _lastRoutineWeek) return null;
  return morningRoutine(week);
}
