import 'package:eisn/features/health/data/health_data_source.dart';
import 'package:eisn/features/health/domain/body_and_sleep.dart';
import 'package:eisn/features/health/domain/health_workout.dart';

/// In-memory [HealthDataSource] for tests. No platform calls.
class FakeHealthDataSource implements HealthDataSource {
  FakeHealthDataSource({
    this.availabilityValue = HealthAvailability.available,
    this.access = false,
    this.grantOnRequest = true,
    this.workoutList = const [],
    this.weightList = const [],
    this.bodyFatList = const [],
    this.sleepList = const [],
  });

  HealthAvailability availabilityValue;
  bool access;

  /// Whether [requestAccess] grants the permission.
  bool grantOnRequest;

  List<HealthWorkout> workoutList;
  List<WeightSample> weightList;
  List<BodyFatSample> bodyFatList;
  List<SleepSession> sleepList;

  int requestCount = 0;
  int installCount = 0;

  @override
  Future<HealthAvailability> availability() async => availabilityValue;

  @override
  Future<bool> hasWorkoutAccess() async => access;

  @override
  Future<bool> requestAccess() async {
    requestCount++;
    access = grantOnRequest;
    return grantOnRequest;
  }

  @override
  Future<void> openInstall() async => installCount++;

  @override
  Future<List<HealthWorkout>> workouts({
    required DateTime from,
    required DateTime to,
  }) async => [
    for (final w in workoutList)
      if (!w.start.isBefore(from) && w.start.isBefore(to)) w,
  ];

  @override
  Future<List<WeightSample>> weights({
    required DateTime from,
    required DateTime to,
  }) async => weightList;

  @override
  Future<List<BodyFatSample>> bodyFat({
    required DateTime from,
    required DateTime to,
  }) async => bodyFatList;

  @override
  Future<List<SleepSession>> sleep({
    required DateTime from,
    required DateTime to,
  }) async => sleepList;
}
