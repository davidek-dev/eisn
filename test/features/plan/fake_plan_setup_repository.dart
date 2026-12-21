import 'package:eisn/features/plan/data/plan_setup_repository.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';

/// In-memory [PlanSetupRepository] for tests that must not open a database.
class FakePlanSetupRepository implements PlanSetupRepository {
  FakePlanSetupRepository([this.stored]);

  PlanSetup? stored;

  /// Makes [save] throw, to test the failure path.
  bool failSaving = false;

  @override
  Future<PlanSetup?> load() async => stored;

  @override
  Future<void> save(PlanSetup setup) async {
    if (failSaving) throw StateError('disk full');
    stored = setup;
  }
}
