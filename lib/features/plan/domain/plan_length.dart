/// How long a plan has to be for a distance, and where it ends.
///
/// The minimum is derived, not chosen: the long run may grow by at most
/// 10 % a week (see `run_walk_extension.dart`), so reaching the peak long
/// run of a distance from the end of the reference tables takes a number of
/// weeks. A plan is never shorter than that, whatever date the owner wants
/// (OD-16 in `docs/sources/open-decisions.md`).
library;

import 'pace_model.dart';
import 'plan_date.dart';
import 'run_walk_extension.dart';
import 'run_walk_plan.dart';
import 'running_goal.dart';

/// The longest training run as a share of the race distance. From the
/// novice programs of Higdon: the 10 K program peaks at 6 mi (about the
/// race), the half marathon at 10 mi of 13.1, the marathon at 20 mi of
/// 26.2. 5 K follows the NHS Couch to 5K, whose last run is 30 min, about
/// the race. Secondary sources, see `docs/sources/plan-length.md`.
double longRunShare(RaceDistance distance) => switch (distance) {
  RaceDistance.fiveKm || RaceDistance.tenKm => 1.0,
  RaceDistance.halfMarathon || RaceDistance.marathon => 0.76,
};

/// Run time in seconds of the peak long run for [distance] at [paces]:
/// the distance of the peak run at the middle of the easy pace range.
int peakLongRunSeconds(RaceDistance distance, RunPaces paces) {
  final easy = (paces.easyFastSecondsPerKm + paces.easySlowSecondsPerKm) / 2;
  return (distance.meters / 1000 * longRunShare(distance) * easy).floor();
}

/// Suggested length of a plan for one distance, in calendar weeks counted
/// from the week of the start (the start week is week 1).
final class PlanLengthLimits {
  const PlanLengthLimits({required this.minWeeks, required this.maxWeeks});

  /// Shortest plan that reaches the peak long run within the weekly limit.
  final int minWeeks;

  /// Longest suggested plan: twice the minimum (OD-16, a heuristic).
  final int maxWeeks;

  /// The first week in which a target date is long enough. A date earlier
  /// in the week of the start, or before it, is too early.
  PlanDate earliestEnd(PlanDate start) =>
      mondayOf(start).addDays(7 * (minWeeks - 1));

  /// The last day of the shortest plan, the Sunday of its last week.
  PlanDate shortestEnd(PlanDate start) => endOfWeeks(start, minWeeks);

  /// The last day of a plan that is [weeks] weeks long.
  PlanDate endOfWeeks(PlanDate start, int weeks) =>
      mondayOf(start).addDays(7 * weeks - 1);

  /// Whether a plan that ends on [end] is within the suggested length.
  bool allows(PlanDate start, PlanDate end) {
    final weeks = weeksBetween(start, end);
    return weeks >= minWeeks && weeks <= maxWeeks;
  }
}

/// The minimum plan has to reach this share of the peak long run in its last
/// loading week. Rounding the runs to 15 s costs a few seconds, so 100 % is
/// not asked for. A heuristic.
const double _peakReach = 0.97;

/// A guard for the search of the minimum plan.
const int _maxLoadingWeeks = 300;

/// The length limits for a plan starting on [start] with [runDays], towards
/// a long run of [peakSeconds].
///
/// The reference tables hold 12 runs, so the extension starts in the week of
/// the 13th run; the weeks before it count towards the plan.
PlanLengthLimits planLengthLimits({
  required PlanDate start,
  required Set<int> runDays,
  required int peakSeconds,
}) {
  final referenceRuns = mainRunProgression.length + easyRunProgression.length;
  final extensionStart = nthRunDay(start, runDays, referenceRuns + 1);
  final referenceWeeks = weeksBetween(start, extensionStart) - 1;
  final reference = generateRunWalkPlan(
    start: start,
    end: extensionStart.addDays(-1),
    runDays: runDays,
  );
  final List<(PlanDate, int)> done = [
    for (final day in reference)
      if (day.session != null)
        (
          day.date,
          day.session!.interval.repeats * day.session!.interval.runSeconds,
        ),
  ];
  final firstWeek = extensionFirstWeekSeconds(done, extensionStart, runDays);
  // The shortest plan is the first one whose last loading week reaches the
  // peak, found on the progression the plan really has (deload weeks and
  // the rounding of the runs included).
  final extensionMonday = mondayOf(extensionStart);
  final firstNumber = referenceWeeks + 1;
  var loading = 1;
  while (loading < _maxLoadingWeeks) {
    final long =
        RunWalkExtension(
          endDate: extensionMonday.addDays(7 * (loading + taperWeeks) - 1),
          peakSeconds: peakSeconds,
        ).longRunSeconds(
          extensionMonday,
          firstWeek: firstWeek,
          firstWeekNumber: firstNumber,
        );
    if (long[loading - 1] >= peakSeconds * _peakReach) break;
    loading++;
  }
  final int minWeeks = referenceWeeks + loading + taperWeeks;
  return PlanLengthLimits(minWeeks: minWeeks, maxWeeks: minWeeks * 2);
}

PlanDate nthRunDay(PlanDate start, Set<int> runDays, int n) {
  var count = 0;
  var day = start;
  while (true) {
    if (runDays.contains(day.weekday) && ++count == n) return day;
    day = day.addDays(1);
  }
}
