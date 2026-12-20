import 'plan_date.dart';
import 'plan_setup.dart';

/// The choices that shape a plan: where it starts, which weekdays have a
/// run and how fast the runner is today.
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

  /// These settings with the run days and the start of the progression of
  /// [setup], which is what the owner chooses when a plan is created.
  PlanSettings withSetup(PlanSetup setup) => PlanSettings(
    week1Monday: week1Monday,
    runWalkStart: setup.runWalkStart,
    runDays: setup.runDays,
    fiveKmTime: fiveKmTime,
  );
}
