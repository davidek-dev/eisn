import 'package:eisn/features/body/data/body_height.dart';
import 'package:eisn/features/goals/data/goals_provider.dart';
import 'package:eisn/features/goals/domain/goal.dart';
import 'package:eisn/features/health/data/health_data_source.dart';
import 'package:eisn/features/health/data/health_history_repository.dart';
import 'package:eisn/features/health/domain/health_history.dart';
import 'package:eisn/features/plan/data/plan_changes_store.dart';
import 'package:eisn/features/plan/domain/plan_changes.dart';
import 'package:eisn/features/run/data/run_providers.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:flutter_riverpod/misc.dart';

/// Body values in memory. Never talks to Health Connect.
class FakeHealthHistoryRepository implements HealthHistoryRepository {
  FakeHealthHistoryRepository([List<HealthSample> samples = const []])
    : samples = [...samples];

  final List<HealthSample> samples;

  @override
  Future<HealthHistory> load() async => HealthHistory(samples);

  @override
  Future<void> saveAll(Iterable<HealthSample> added) async =>
      samples.addAll(added);

  @override
  Future<bool> sync(HealthDataSource source, DateTime now) async => false;
}

class FakePlanChangesRepository implements PlanChangesRepository {
  FakePlanChangesRepository([this.changes = PlanChanges.none]);

  PlanChanges changes;

  /// When set, saving throws it.
  Object? error;

  @override
  Future<PlanChanges> load() async => changes;

  @override
  Future<void> save(PlanChanges next) async {
    if (error case final error?) throw error;
    changes = next;
  }
}

class FakeBodyHeightRepository implements BodyHeightRepository {
  FakeBodyHeightRepository([this.height]);

  int? height;

  @override
  Future<int?> load() async => height;

  @override
  Future<void> save(int centimetres) async => height = centimetres;
}

class FakeSeenGoalsRepository implements SeenGoalsRepository {
  FakeSeenGoalsRepository([this.seen = const {}]);

  Set<String> seen;

  @override
  Future<Set<String>> load() async => {...seen};

  @override
  Future<void> save(Set<String> ids) async => seen = ids;
}

/// Overrides for everything the home screen reads besides the plan, so no
/// test opens the real database.
List<Override> homeOverrides({
  List<RunSummary> runs = const [],
  List<HealthSample> health = const [],
  Map<int, int> feels = const {},
  FakePlanChangesRepository? changes,
  int? height,
  List<GoalProgress> goals = const [],
  FakeSeenGoalsRepository? seen,
}) => [
  runHistoryProvider.overrideWith((ref) async => runs),
  runFeelsProvider.overrideWith((ref) async => feels),
  healthHistoryRepositoryProvider.overrideWithValue(
    FakeHealthHistoryRepository(health),
  ),
  planChangesRepositoryProvider.overrideWithValue(
    changes ?? FakePlanChangesRepository(),
  ),
  seenGoalsRepositoryProvider.overrideWithValue(
    seen ?? FakeSeenGoalsRepository(),
  ),
  goalsProvider.overrideWith((ref) async => goals),
  bodyHeightRepositoryProvider.overrideWithValue(
    FakeBodyHeightRepository(height),
  ),
];
