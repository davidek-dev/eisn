import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/plan_settings_provider.dart';
import '../data/plan_setup_store.dart';
import '../domain/plan_date.dart';
import '../domain/plan_setup.dart';

part 'plan_setup_view_model.g.dart';

/// What the plan setup screen shows. Immutable.
final class PlanSetupState {
  const PlanSetupState({
    required this.runDays,
    this.saving = false,
    this.saveFailed = false,
  });

  /// The weekdays picked so far, 1 (Monday) to 7 (Sunday).
  final Set<int> runDays;

  /// The plan is being stored.
  final bool saving;

  /// The last try to store the plan failed.
  final bool saveFailed;

  /// A plan needs at least one run day.
  bool get canStart => runDays.isNotEmpty && !saving;

  PlanSetupState _copyWith({
    Set<int>? runDays,
    bool? saving,
    bool? saveFailed,
  }) => PlanSetupState(
    runDays: runDays ?? this.runDays,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// ViewModel of the plan setup (EIS-51): the run days the owner picks and
/// the command that creates the plan.
///
/// Starts from the run days of the current plan. Nothing is stored before
/// [start].
@riverpod
class PlanSetupViewModel extends _$PlanSetupViewModel {
  @override
  PlanSetupState build() =>
      PlanSetupState(runDays: ref.read(planSettingsProvider).runDays);

  /// Picks or drops [weekday] ([DateTime.monday] to [DateTime.sunday]).
  void toggle(int weekday) {
    if (state.saving) return;
    final days = {...state.runDays};
    if (!days.remove(weekday)) days.add(weekday);
    state = state._copyWith(runDays: days, saveFailed: false);
  }

  /// Creates the plan: the picked run days, with the run/walk progression
  /// starting today. Returns whether the plan was stored.
  ///
  /// Does nothing and returns false without a run day.
  Future<bool> start() async {
    if (!state.canStart) return false;
    final setup = PlanSetup(
      runDays: state.runDays,
      runWalkStart: PlanDate.fromLocal(ref.read(nowProvider)),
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
