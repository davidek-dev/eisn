/// The plan for one calendar week: seven days, planned volume and a focus
/// derived from what the week contains.
///
/// The current plan (`mk.py`) has no weekly focus text. Only the superseded
/// `gen.py` has one. The focus is therefore derived here from the week
/// index and the planned runs, so no plan data is added and no text is
/// ported.
///
/// A week counts as deload or taper only when the planned minutes are
/// lower than the week before and the plan does not run out inside it, so
/// the label never promises a lighter week the plan does not deliver.
///
/// Planned volume is the sum of the run/walk sessions in minutes. The
/// +10 % weekly volume limit (`docs/sources/weekly-volume.md`) is not
/// checked here. The deload rhythm (`docs/sources/deload.md`) is inherited
/// from the superseded plan and still open as OD-3 in
/// `docs/sources/open-decisions.md`.
library;

import 'day_plan.dart';
import 'plan_date.dart';
import 'plan_length.dart';
import 'plan_settings.dart';
import 'plan_week.dart';
import 'run_walk_extension.dart';
import 'run_walk_plan.dart';

/// What a week is mainly about. Derived, never stored.
enum WeekFocus {
  /// A normal week with runs.
  build,

  /// A scheduled deload week ([isDeloadWeek]) that is lighter than the
  /// week before.
  deload,

  /// A lighter reduced week that is not a deload week: taper and race
  /// week (week 28 on).
  taper,
}

/// One calendar week of the plan, Monday to Sunday. Immutable.
final class WeekPlan {
  WeekPlan({
    required this.monday,
    required this.weekIndex,
    required List<DayPlan> days,
    this.previousPlannedMinutes = 0,
    this.referenceWeekRules = true,
    this.isTaperWeek = false,
    this.isExtensionDeloadWeek = false,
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

  /// [plannedMinutes] of the week before, the baseline for "lighter".
  final int previousPlannedMinutes;

  /// Whether the deload and taper weeks of `gen.py` ([isDeloadWeek],
  /// [isReducedWeek]) apply. They do not in a plan that has a goal: its
  /// progression has its own deload weeks ([isExtensionDeloadWeek]) and
  /// tapers by its end date.
  final bool referenceWeekRules;

  /// Whether the week is one of the last [taperWeeks] weeks of a plan with
  /// a goal. Taper weeks are lighter by design, so unlike a deload week
  /// they are labelled even when the plan ends inside them.
  final bool isTaperWeek;

  /// Whether the week is a deload week of the progression after run 12
  /// ([deloadEvery]th plan week). Marked only when the planned run time is
  /// really lighter than the week before.
  final bool isExtensionDeloadWeek;

  /// Minutes of all planned runs, warm-up, cool-down and follow-up
  /// included.
  int get plannedMinutes =>
      days.fold(0, (sum, day) => sum + (day.runWalk?.totalMinutes ?? 0));

  bool get _hasRuns => days.any((d) => d.runWalk != null);

  /// Whether the progression tables run out inside this week. Such a week
  /// is short because the plan ends, not because it is planned lighter.
  bool get hasEndedDays => days.any((d) => d.phase == PlanPhase.ended);

  /// Whether the planned runs are fewer minutes than the week before. A
  /// week with ended days is never lighter in this sense.
  bool get isLighterThanPrevious =>
      _hasRuns && !hasEndedDays && plannedMinutes < previousPlannedMinutes;

  /// Whether this is a deload week: scheduled by [isDeloadWeek] and really
  /// lighter than the week before. The current plan (`mk.py`) has no
  /// deload week, so a scheduled week that is not lighter is not marked.
  bool get isDeload =>
      !isTaperWeek &&
      ((referenceWeekRules && isDeloadWeek(weekIndex)) ||
          isExtensionDeloadWeek) &&
      isLighterThanPrevious;

  /// Whether the week is reduced by [isReducedWeek] and really lighter
  /// than the week before: a deload week, taper or race week.
  bool get isReduced =>
      (isTaperWeek && _hasRuns) ||
      (referenceWeekRules && isReducedWeek(weekIndex) && isLighterThanPrevious);

  /// The focus of the week, or null when it has no run (before the start
  /// or after the end of the progression).
  WeekFocus? get focus {
    if (!_hasRuns) return null;
    if (isDeload) return WeekFocus.deload;
    if (isReduced) return WeekFocus.taper;
    return WeekFocus.build;
  }
}

/// The week that contains [day], Monday to Sunday.
///
/// [skipped] holds the run days the owner skipped, see `generateRunWalkPlan`.
WeekPlan weekPlanFor(
  PlanDate day,
  PlanSettings settings, {
  Set<PlanDate> skipped = const {},
}) {
  final monday = day.addDays(1 - day.weekday);
  final end = settings.endDate;
  // Plan week numbers count from the week of the plan start.
  final weekNumber = weeksBetween(settings.runWalkStart, monday);
  final taperFrom = end == null
      ? null
      : mondayOf(end).addDays(-7 * (taperWeeks - 1));
  return WeekPlan(
    referenceWeekRules: settings.extension == null,
    isExtensionDeloadWeek: _isExtensionDeload(monday, weekNumber, settings),
    isTaperWeek:
        taperFrom != null &&
        !monday.isBefore(taperFrom) &&
        !monday.isAfter(end!),
    monday: monday,
    weekIndex: planWeekIndex(monday, week1Monday: settings.week1Monday),
    days: dayPlansForWeek(monday, settings, skipped: skipped),
    previousPlannedMinutes: dayPlansForWeek(
      monday.addDays(-7),
      settings,
      skipped: skipped,
    ).fold(0, (sum, day) => sum + (day.runWalk?.totalMinutes ?? 0)),
  );
}

/// Whether the week of [monday] is a deload week of the progression after
/// run 12, by the same rule as the generator ([isDeloadExtensionWeek]):
/// never a reference week, the handover week or the last loading week.
bool _isExtensionDeload(
  PlanDate monday,
  int weekNumber,
  PlanSettings settings,
) {
  final extension = settings.extension;
  if (extension == null) return false;
  final first = mondayOf(
    nthRunDay(
      settings.runWalkStart,
      settings.runDays,
      mainRunProgression.length + easyRunProgression.length + 1,
    ),
  );
  if (monday.isBefore(first)) return false;
  final firstNumber = weeksBetween(settings.runWalkStart, first);
  final loading = weeksBetween(first, extension.endDate) - taperWeeks;
  return isDeloadExtensionWeek(
    weeksBetween(first, monday) - 1,
    loading,
    firstNumber,
  );
}
