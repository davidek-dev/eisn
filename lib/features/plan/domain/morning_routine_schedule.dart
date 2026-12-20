/// On which weekdays the morning routine (core and mobility) is scheduled.
///
/// A pure function of the run days, so the schedule follows whatever days
/// the plan settings choose. The rules and what is sourced:
///
/// - Frequency: two days a week. `mk.py` has no routine; the superseded
///   `gen.py` schedules it twice a week. ACSM 2009 and Garber 2011 name
///   2 to 3 days a week with rest between sessions for resistance and
///   neuromotor work, so two is the lowest sourced frequency, chosen as
///   the most conservative (OD-12 in `docs/sources/open-decisions.md`).
/// - Not on consecutive days (ACSM 2009: at least one day between
///   sessions of the same muscle group).
/// - Placement: rest days first, so the routine does not add to a run day.
///   Only when no two non-consecutive rest days exist (for example 6 or 7
///   run days) does it share a day with a run, after the run as `gen.py` does on Wednesday. This
///   preference and any minimum gap to a hard run are open decisions
///   (OD-12); no source gives a number.
/// - Among the allowed choices the days are as far apart as possible, then
///   the earliest in the week, so the result is deterministic.
library;

/// The weekdays ([DateTime.monday] to [DateTime.sunday]) of the morning
/// routine for a week with runs on [runDays]. Always two days.
Set<int> morningRoutineDays(Set<int> runDays) {
  (int, int)? best;
  (int, int, int, int)? bestKey;

  for (var a = DateTime.monday; a <= DateTime.sunday; a++) {
    for (var b = a + 1; b <= DateTime.sunday; b++) {
      // Distance around the week, so Sunday and Monday count as 1 apart.
      final gap = (b - a) < 7 - (b - a) ? b - a : 7 - (b - a);
      if (gap < 2) continue;
      final onRunDays =
          (runDays.contains(a) ? 1 : 0) + (runDays.contains(b) ? 1 : 0);
      final key = (onRunDays, -gap, a, b);
      if (bestKey == null || _less(key, bestKey)) {
        bestKey = key;
        best = (a, b);
      }
    }
  }
  return {best!.$1, best.$2};
}

bool _less((int, int, int, int) x, (int, int, int, int) y) {
  if (x.$1 != y.$1) return x.$1 < y.$1;
  if (x.$2 != y.$2) return x.$2 < y.$2;
  if (x.$3 != y.$3) return x.$3 < y.$3;
  return x.$4 < y.$4;
}
