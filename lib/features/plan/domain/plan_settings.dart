import 'pace_model.dart';
import 'plan_changes.dart';
import 'plan_date.dart';
import 'plan_length.dart';
import 'plan_setup.dart';
import 'run_walk_extension.dart';
import 'running_goal.dart';

/// The choices that shape a plan: where it starts, which weekdays have a
/// run, how fast the runner is today and where the plan is going.
///
/// Immutable. The plan engine reads these and never changes them. Where
/// they come from (plan creation, stored settings) is not decided here.
final class PlanSettings {
  /// Throws [ArgumentError] when [week1Monday] is not a Monday, when
  /// [runDays] is empty or holds a weekday outside 1 to 7.
  PlanSettings({
    required this.week1Monday,
    required this.runWalkStart,
    required Set<int> runDays,
    required this.fiveKmTime,
    this.goalDistance,
    this.endDate,
    this.changes = PlanChanges.none,
  }) : runDays = Set.unmodifiable(runDays) {
    if (week1Monday.weekday != DateTime.monday) {
      throw ArgumentError.value(week1Monday, 'week1Monday', 'not a Monday');
    }
    if (runDays.isEmpty ||
        runDays.any((d) => d < DateTime.monday || d > DateTime.sunday)) {
      throw ArgumentError.value(
        runDays,
        'runDays',
        'must hold weekdays from 1 (Monday) to 7 (Sunday)',
      );
    }
  }

  /// Monday of plan week 1, the anchor of the week index and of the
  /// morning routine levels (`W1_MON` in `gen.py`).
  final PlanDate week1Monday;

  /// First day of the run/walk progression. The first run on or after this
  /// day is the first main run.
  final PlanDate runWalkStart;

  /// Weekdays ([DateTime.monday] to [DateTime.sunday]) with a run. Every
  /// other day is a rest day. Chosen at plan creation (OD-4 in
  /// `docs/sources/open-decisions.md`).
  final Set<int> runDays;

  /// Current 5 km time, the input of the pace model.
  final Duration fiveKmTime;

  /// The distance the plan trains for, or null for the reference tables
  /// only: the plan then ends after their 12 runs.
  final RaceDistance? goalDistance;

  /// Last day of the plan (a race, for example), set together with
  /// [goalDistance].
  final PlanDate? endDate;

  /// Single days the owner moved or made shorter.
  final PlanChanges changes;

  /// The progression after the reference tables, or null without a goal.
  RunWalkExtension? get extension {
    final distance = goalDistance;
    final end = endDate;
    if (distance == null || end == null) return null;
    return RunWalkExtension(endDate: end, peakSeconds: _peakSeconds(distance));
  }

  int _peakSeconds(RaceDistance distance) =>
      peakLongRunSeconds(distance, RunPaces.fromFiveKm(fiveKmTime));

  /// The shortest and longest suggested plan for [distance], starting on
  /// [runWalkStart] with these [runDays].
  PlanLengthLimits lengthLimits(RaceDistance distance) => planLengthLimits(
    start: runWalkStart,
    runDays: runDays,
    peakSeconds: _peakSeconds(distance),
  );

  /// These settings with the goal [distance] and the last day [end].
  PlanSettings withGoal(RaceDistance distance, PlanDate end) => PlanSettings(
    week1Monday: week1Monday,
    runWalkStart: runWalkStart,
    runDays: runDays,
    fiveKmTime: fiveKmTime,
    goalDistance: distance,
    endDate: end,
  );

  /// These settings with the owner's changes to single days.
  PlanSettings withChanges(PlanChanges changes) => PlanSettings(
    week1Monday: week1Monday,
    runWalkStart: runWalkStart,
    runDays: runDays,
    fiveKmTime: fiveKmTime,
    goalDistance: goalDistance,
    endDate: endDate,
    changes: changes,
  );

  /// These settings with the run days and the start of the progression of
  /// [setup], which is what the owner chooses when a plan is created.
  ///
  /// A setup without a last day plans the shortest plan that is long enough
  /// for its distance.
  PlanSettings withSetup(PlanSetup setup) {
    final base = PlanSettings(
      week1Monday: week1Monday,
      runWalkStart: setup.runWalkStart,
      runDays: setup.runDays,
      fiveKmTime: fiveKmTime,
    );
    return base.withGoal(
      setup.distance,
      setup.endDate ??
          base.lengthLimits(setup.distance).shortestEnd(setup.runWalkStart),
    );
  }
}
