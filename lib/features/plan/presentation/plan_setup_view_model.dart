import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/plan_settings_provider.dart';
import '../data/plan_setup_store.dart';
import '../domain/plan_date.dart';
import '../domain/plan_length.dart';
import '../domain/plan_settings.dart';
import '../domain/plan_setup.dart';
import '../domain/run_walk_extension.dart';
import '../domain/running_goal.dart';

part 'plan_setup_view_model.g.dart';

/// How the owner sets the end of the plan.
enum PlanEndMode {
  /// A number of weeks, within the suggested minimum and maximum.
  weeks,

  /// A target date, for example a race.
  date,
}

/// What the plan setup screen shows. Immutable.
final class PlanSetupState {
  const PlanSetupState({
    required this.runDays,
    required this.start,
    required this.distance,
    required this.limits,
    required this.mode,
    required this.weeks,
    this.targetDate,
    this.saving = false,
    this.saveFailed = false,
  });

  /// The weekdays picked so far, 1 (Monday) to 7 (Sunday).
  final Set<int> runDays;

  /// The day the plan starts: today.
  final PlanDate start;

  /// The distance the plan trains for.
  final RaceDistance distance;

  /// Suggested length for [distance] and [runDays].
  final PlanLengthLimits limits;

  final PlanEndMode mode;

  /// The chosen length in weeks, always within [limits].
  final int weeks;

  /// The picked target date, or null before one is picked.
  final PlanDate? targetDate;

  /// The plan is being stored.
  final bool saving;

  /// The last try to store the plan failed.
  final bool saveFailed;

  /// The last day of the plan, or null while no target date is picked.
  PlanDate? get endDate => switch (mode) {
    PlanEndMode.weeks => limits.endOfWeeks(start, weeks),
    PlanEndMode.date => targetDate,
  };

  /// The target date is before the plan can safely reach the distance. The
  /// plan is never shortened for it.
  bool get dateTooEarly {
    final date = targetDate;
    return mode == PlanEndMode.date &&
        date != null &&
        weeksBetween(start, date) < limits.minWeeks;
  }

  /// The earliest target date that is long enough.
  PlanDate get earliestDate => limits.earliestEnd(start);

  /// A plan needs a run day and, for a target date, a date that is long
  /// enough.
  bool get canStart =>
      runDays.isNotEmpty && !saving && endDate != null && !dateTooEarly;

  PlanSetupState _copyWith({
    Set<int>? runDays,
    RaceDistance? distance,
    PlanLengthLimits? limits,
    PlanEndMode? mode,
    int? weeks,
    PlanDate? targetDate,
    bool? saving,
    bool? saveFailed,
  }) => PlanSetupState(
    runDays: runDays ?? this.runDays,
    start: start,
    distance: distance ?? this.distance,
    limits: limits ?? this.limits,
    mode: mode ?? this.mode,
    weeks: weeks ?? this.weeks,
    targetDate: targetDate ?? this.targetDate,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// ViewModel of the plan setup (EIS-51, EIS-64): the run days, the distance
/// and the end of the plan the owner picks, and the command that creates
/// the plan.
///
/// Starts from the current plan. Nothing is stored before [start]. The
/// owner can restart at any time: a new plan begins today.
@riverpod
class PlanSetupViewModel extends _$PlanSetupViewModel {
  late PlanSettings _base;

  @override
  PlanSetupState build() {
    final current = ref.read(planSettingsProvider);
    final start = PlanDate.fromLocal(ref.read(nowProvider));
    _base = PlanSettings(
      week1Monday: current.week1Monday,
      runWalkStart: start,
      runDays: current.runDays,
      fiveKmTime: current.fiveKmTime,
    );
    final distance = current.goalDistance ?? RaceDistance.fiveKm;
    final limits = _limits(current.runDays, distance, start);
    return PlanSetupState(
      runDays: current.runDays,
      start: start,
      distance: distance,
      limits: limits,
      mode: PlanEndMode.weeks,
      weeks: limits.minWeeks,
    );
  }

  PlanLengthLimits _limits(
    Set<int> runDays,
    RaceDistance distance,
    PlanDate s,
  ) => PlanSettings(
    week1Monday: _base.week1Monday,
    runWalkStart: s,
    runDays: runDays,
    fiveKmTime: _base.fiveKmTime,
  ).lengthLimits(distance);

  /// Picks or drops [weekday] ([DateTime.monday] to [DateTime.sunday]).
  void toggle(int weekday) {
    if (state.saving) return;
    final days = {...state.runDays};
    if (!days.remove(weekday)) days.add(weekday);
    _update(runDays: days);
  }

  /// Picks the distance the plan trains for.
  void selectDistance(RaceDistance distance) {
    if (state.saving) return;
    _update(distance: distance);
  }

  /// Chooses between a length in weeks and a target date.
  void selectMode(PlanEndMode mode) {
    if (state.saving) return;
    state = state._copyWith(mode: mode, saveFailed: false);
  }

  /// Sets the length in weeks, kept within the suggested minimum and maximum.
  void setWeeks(int weeks) {
    if (state.saving) return;
    state = state._copyWith(
      weeks: weeks.clamp(state.limits.minWeeks, state.limits.maxWeeks),
      saveFailed: false,
    );
  }

  /// Sets the target date. A date that is too early is kept so the screen
  /// can say so, but it cannot be started.
  void setTargetDate(PlanDate date) {
    if (state.saving) return;
    state = state._copyWith(targetDate: date, saveFailed: false);
  }

  void _update({Set<int>? runDays, RaceDistance? distance}) {
    final days = runDays ?? state.runDays;
    final newDistance = distance ?? state.distance;
    final limits = days.isEmpty
        ? state.limits
        : _limits(days, newDistance, state.start);
    state = state._copyWith(
      runDays: days,
      distance: newDistance,
      limits: limits,
      weeks: state.weeks.clamp(limits.minWeeks, limits.maxWeeks),
      saveFailed: false,
    );
  }

  /// Creates the plan: the picked run days and distance, with the run/walk
  /// progression starting today and ending on the chosen day. Returns
  /// whether the plan was stored.
  ///
  /// Does nothing and returns false without a run day, or with a target
  /// date that is too early.
  Future<bool> start() async {
    if (!state.canStart) return false;
    final setup = PlanSetup(
      runDays: state.runDays,
      runWalkStart: state.start,
      distance: state.distance,
      endDate: state.endDate,
    );
    state = state._copyWith(saving: true, saveFailed: false);
    try {
      await ref.read(planSetupStoreProvider.notifier).save(setup);
    } on Object {
      if (ref.mounted) state = state._copyWith(saving: false, saveFailed: true);
      return false;
    }
    if (ref.mounted) state = state._copyWith(saving: false);
    return true;
  }
}
