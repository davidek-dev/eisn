/// Week index and deload rhythm of the plan engine.
///
/// Ported from `tool/reference/plan_generator/sessions.py` (`DELOAD`) and
/// `gen.py` (`monday`). The week index has preparation weeks -4 to -1
/// followed directly by main weeks 1 to 29. There is no week 0.
///
/// The deload rhythm is coaching practice from the superseded triathlon
/// plan; no published source supports every 4th week specifically. See
/// `docs/sources/deload.md` and `docs/sources/open-decisions.md` (OD-3).
///
/// Days are plain calendar dates ([PlanDate]). Callers convert the clock
/// with [PlanDate.fromLocal], so a UTC instant never shifts the day.
library;

import 'plan_date.dart';

/// Main weeks with reduced volume: every 4th week up to 24.
///
/// Taken verbatim from `DELOAD` in `sessions.py`. Week 28 (taper) is not
/// a deload week, but it is reduced as well, see [isReducedWeek].
const Set<int> deloadWeeks = {4, 8, 12, 16, 20, 24};

/// Whether [week] is a deload week.
bool isDeloadWeek(int week) => deloadWeeks.contains(week);

/// Whether [week] runs at reduced volume: a deload week or any week from
/// 28 on (taper and race week). Mirrors `w in DELOAD or w >= 28` in
/// `sessions.py`.
bool isReducedWeek(int week) => isDeloadWeek(week) || week >= 28;

/// Monday of [week], counted from [week1Monday].
///
/// Mirrors `monday(w)` in `gen.py`: negative weeks count back from week 1,
/// so week -1 is the week right before week 1. Throws [ArgumentError] for
/// week 0 or when [week1Monday] is not a Monday.
PlanDate mondayOfPlanWeek(int week, {required PlanDate week1Monday}) {
  if (week == 0) {
    throw ArgumentError.value(week, 'week', 'there is no week 0');
  }
  _checkMonday(week1Monday);
  final offsetWeeks = week < 0 ? week : week - 1;
  return week1Monday.addDays(7 * offsetWeeks);
}

/// Week index of the calendar day [day], counted from [week1Monday].
///
/// Days before [week1Monday] get negative indices (-1 for the week right
/// before), so the result is never 0. Throws [ArgumentError] when
/// [week1Monday] is not a Monday.
int planWeekIndex(PlanDate day, {required PlanDate week1Monday}) {
  _checkMonday(week1Monday);
  final weeks = (week1Monday.daysUntil(day) / 7).floor();
  return weeks >= 0 ? weeks + 1 : weeks;
}

void _checkMonday(PlanDate week1Monday) {
  if (week1Monday.weekday != DateTime.monday) {
    throw ArgumentError.value(week1Monday, 'week1Monday', 'not a Monday');
  }
}
