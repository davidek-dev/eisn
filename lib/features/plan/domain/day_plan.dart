/// What the plan prescribes for one calendar day.
///
/// Combines the run/walk plan (`mk.py`, `run_walk_plan.dart`) and the
/// morning routine (`morning_routine.dart`). `mk.py` has no morning
/// routine, so the routine follows the schedule of the superseded `gen.py`:
/// Monday and Wednesday, twice a week, which is the lowest frequency of the
/// ACSM guidance for resistance and neuromotor work (2 to 3 days a week),
/// see `docs/sources/morning-routine.md`. Whether that fits 5 run days is
/// an open decision (OD-12 in `docs/sources/open-decisions.md`). The short
/// Saturday activation of `gen.py` (`mr_short`) is not ported.
library;

import 'morning_routine.dart';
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

  /// The progression tables are used up. The reference never extends them.
  ended,
}

/// The plan for one day. Immutable.
final class DayPlan {
  const DayPlan({
    required this.date,
    required this.phase,
    this.runWalk,
    this.morningRoutine,
  });

  final PlanDate date;
  final PlanPhase phase;

  /// The run of the day, or null on a rest day and outside the plan.
  final RunWalkSession? runWalk;

  /// The morning routine of the day, or null when none is scheduled.
  final MorningRoutine? morningRoutine;

  /// A day inside the plan without a run.
  bool get isRestDay => phase == PlanPhase.active && runWalk == null;
}

/// First and last plan week that schedule a morning routine: the
/// preparation weeks -4 to -1 and main weeks 1 to 29 of `gen.py`.
const int _firstRoutineWeek = -4;
const int _lastRoutineWeek = 29;

/// The days of the week with a morning routine, as in `gen.py`.
const Set<int> _routineDays = {DateTime.monday, DateTime.wednesday};

/// The plan for [date] under [settings].
///
/// Runs the reference rules from [PlanSettings.runWalkStart] up to [date],
/// so the result matches [generateRunWalkPlan] day by day. Pure: the same
/// input always gives the same plan.
DayPlan dayPlanFor(PlanDate date, PlanSettings settings) {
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
    ).last;
  } on StateError {
    // The progression tables hold 12 runs and are not extended.
    return DayPlan(date: date, phase: PlanPhase.ended, morningRoutine: routine);
  }
  return DayPlan(
    date: date,
    phase: PlanPhase.active,
    runWalk: day.session,
    morningRoutine: routine,
  );
}

MorningRoutine? _routineFor(PlanDate date, PlanSettings settings) {
  if (!_routineDays.contains(date.weekday)) return null;
  final week = planWeekIndex(date, week1Monday: settings.week1Monday);
  if (week < _firstRoutineWeek || week > _lastRoutineWeek) return null;
  return morningRoutine(week);
}
