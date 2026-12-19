/// The plan for one calendar week: seven days, planned volume and a focus
/// derived from what the week contains.
///
/// The current plan (`mk.py`) has no weekly focus text. Only the superseded
/// `gen.py` has one. The focus is therefore derived here from the week
/// index and the planned runs, so no plan data is added and no text is
/// ported.
///
/// Planned volume is the sum of the run/walk sessions in minutes. The
/// +10 % weekly volume limit (`docs/sources/weekly-volume.md`) is not
/// checked here. The deload rhythm (`docs/sources/deload.md`) is inherited
/// from the superseded plan and still open as OD-3 in
/// `docs/sources/open-decisions.md`.
library;

import 'day_plan.dart';
import 'plan_date.dart';
import 'plan_settings.dart';
import 'plan_week.dart';

/// What a week is mainly about. Derived, never stored.
enum WeekFocus {
  /// A normal week with runs.
  build,

  /// A deload week ([isDeloadWeek]): reduced volume to recover.
  deload,

  /// A reduced week that is not a deload week: taper and race week
  /// (week 28 on).
  taper,
}

/// One calendar week of the plan, Monday to Sunday. Immutable.
final class WeekPlan {
  WeekPlan({
    required this.monday,
    required this.weekIndex,
    required List<DayPlan> days,
  }) : days = List.unmodifiable(days) {
    if (days.length != 7) {
      throw ArgumentError.value(days.length, 'days', 'a week has 7 days');
    }
  }

  final PlanDate monday;

  /// Plan week index, see [planWeekIndex]. Never 0.
  final int weekIndex;

  /// The seven days, Monday first.
  final List<DayPlan> days;

  /// Minutes of all planned runs, warm-up, cool-down and follow-up
  /// included.
  int get plannedMinutes =>
      days.fold(0, (sum, day) => sum + (day.runWalk?.totalMinutes ?? 0));

  /// Whether this is a deload week.
  bool get isDeload => isDeloadWeek(weekIndex);

  /// Whether the week has reduced volume: deload, taper or race week.
  bool get isReduced => isReducedWeek(weekIndex);

  /// The focus of the week, or null when the plan has no run in it (before
  /// the start or after the end of the progression) and it is not reduced.
  WeekFocus? get focus {
    if (isDeload) return WeekFocus.deload;
    if (isReduced) return WeekFocus.taper;
    if (days.any((d) => d.runWalk != null)) return WeekFocus.build;
    return null;
  }
}

/// The week that contains [day], Monday to Sunday.
WeekPlan weekPlanFor(PlanDate day, PlanSettings settings) {
  final monday = day.addDays(1 - day.weekday);
  return WeekPlan(
    monday: monday,
    weekIndex: planWeekIndex(monday, week1Monday: settings.week1Monday),
    days: dayPlansForWeek(monday, settings),
  );
}
