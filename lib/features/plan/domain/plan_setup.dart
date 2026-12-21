import 'plan_date.dart';
import 'running_goal.dart';

/// What the owner chooses when a plan is created: which weekdays have a
/// run, the day the run/walk progression starts, the distance the plan
/// trains for and the last day of the plan.
///
/// The number of run days is a choice, not a fixed rule (OD-4 in
/// `docs/sources/open-decisions.md`). Changing the weekdays of a running
/// plan would recount past runs, because the plan engine replays the
/// progression from [runWalkStart] (`dayPlanFor`). A new choice is
/// therefore a new plan: it starts a new progression on the day it is made.
///
/// Immutable.
final class PlanSetup {
  /// Throws [ArgumentError] when [runDays] is empty or holds a weekday
  /// outside 1 to 7.
  PlanSetup({
    required Set<int> runDays,
    required this.runWalkStart,
    this.distance = RaceDistance.fiveKm,
    this.endDate,
  }) : runDays = Set.unmodifiable(runDays) {
    if (runDays.isEmpty ||
        runDays.any((d) => d < DateTime.monday || d > DateTime.sunday)) {
      throw ArgumentError.value(
        runDays,
        'runDays',
        'must hold weekdays from 1 (Monday) to 7 (Sunday)',
      );
    }
  }

  /// Weekdays ([DateTime.monday] to [DateTime.sunday]) with a run. Every
  /// other day is a rest day.
  final Set<int> runDays;

  /// First day of the run/walk progression. The first run on or after
  /// this day is the first main run.
  final PlanDate runWalkStart;

  /// The distance the plan trains for.
  final RaceDistance distance;

  /// Last day of the plan, a race for example, or null for the shortest
  /// plan that is long enough for [distance]. Plans stored before the length
  /// was a choice have none.
  final PlanDate? endDate;

  @override
  bool operator ==(Object other) =>
      other is PlanSetup &&
      other.runWalkStart == runWalkStart &&
      other.distance == distance &&
      other.endDate == endDate &&
      other.runDays.length == runDays.length &&
      other.runDays.containsAll(runDays);

  @override
  int get hashCode => Object.hash(
    runWalkStart,
    distance,
    endDate,
    Object.hashAllUnordered(runDays),
  );

  @override
  String toString() =>
      'PlanSetup(${runDays.toList()..sort()}, $runWalkStart, '
      '${distance.name}, $endDate)';
}
