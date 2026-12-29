import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/plan_setup.dart';
import 'plan_changes_store.dart';
import 'plan_setup_repository.dart';

part 'plan_setup_store.g.dart';

/// The plan the owner created, or null while none exists.
///
/// Kept alive: the plan settings of the whole app derive from it, and the
/// startup loads it before the first screen. The state is null when no plan
/// was created yet; the app then runs on its interim plan.
@Riverpod(keepAlive: true)
class PlanSetupStore extends _$PlanSetupStore {
  @override
  Future<PlanSetup?> build() => ref.read(planSetupRepositoryProvider).load();

  /// Makes [setup] the plan at once and stores it. If storing fails the
  /// previous plan comes back and the error is rethrown, so the screen
  /// never shows a plan that is lost on the next start.
  Future<void> save(PlanSetup setup) async {
    final previous = state;
    state = AsyncData(setup);
    try {
      await ref.read(planSetupRepositoryProvider).save(setup);
      // Moved days belong to the plan they were made in.
      await ref.read(planChangesStoreProvider.notifier).clear();
    } on Object {
      state = previous;
      rethrow;
    }
  }
}
