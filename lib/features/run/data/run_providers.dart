import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../plan/data/training_log_repository.dart';
import '../domain/run_interval_plan.dart';
import 'geolocator_location_access.dart';
import 'geolocator_position_source.dart';
import 'location_access.dart';
import 'run_repository.dart';
import 'run_tracker.dart';

part 'run_providers.g.dart';

/// The location permission of the phone. Override in tests with a fake.
@Riverpod(keepAlive: true)
LocationAccess locationAccess(Ref ref) => GeolocatorLocationAccess();

/// Finished runs, newest first, for the run section. Invalidated when a
/// run has been stored.
@riverpod
Future<List<RunSummary>> runHistory(Ref ref) =>
    ref.watch(runRepositoryProvider).runs();

/// Builds a [RunTracker] on the real location source. Override in tests
/// with a factory that returns a tracker on a fake source.
typedef RunTrackerFactory =
    RunTracker Function({
      required RunNotificationText notification,
      IntervalPlan? plan,
    });

@Riverpod(keepAlive: true)
RunTrackerFactory runTrackerFactory(Ref ref) {
  final repository = ref.watch(runRepositoryProvider);
  return ({required notification, plan}) => RunTracker(
    source: GeolocatorPositionSource(notification: notification),
    repository: repository,
    plan: plan,
  );
}

/// Id of a run that was rescued at this start of the app, null when there is
/// none or the owner has seen the note.
@Riverpod(keepAlive: true)
class RecoveredRun extends _$RecoveredRun {
  @override
  int? build() => null;

  void show(int id) => state = id;

  void seen() => state = null;
}

/// How every logged run felt, 1 to 10, by run id.
@riverpod
Future<Map<int, int>> runFeels(Ref ref) async {
  final runs = await ref.watch(runHistoryProvider.future);
  final logs = await ref
      .watch(trainingLogRepositoryProvider)
      .logsFor([for (final r in runs) ?r.trainingSessionId]);
  return {
    for (final r in runs)
      if (logs[r.trainingSessionId]?.feel case final feel?) r.id: feel,
  };
}
