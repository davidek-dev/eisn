import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

import '../domain/body_and_sleep.dart';
import '../domain/health_workout.dart';
import 'health_data_source.dart';
import 'health_point_mapping.dart';

/// The permissions eisn. asks for, all read only. Each one is also
/// declared in `AndroidManifest.xml`; keep both lists in step.
///
/// | type | Health Connect permission | used for |
/// | --- | --- | --- |
/// | WORKOUT | READ_EXERCISE | runs and strength sessions |
/// | DISTANCE_DELTA | READ_DISTANCE | distance of a workout |
/// | HEART_RATE | READ_HEART_RATE | average heart rate of a workout |
/// | WEIGHT | READ_WEIGHT | body weight |
/// | BODY_FAT_PERCENTAGE | READ_BODY_FAT | body fat |
/// | SLEEP_SESSION | READ_SLEEP | sleep |
const healthReadTypes = <HealthDataType>[
  HealthDataType.WORKOUT,
  HealthDataType.DISTANCE_DELTA,
  HealthDataType.HEART_RATE,
  HealthDataType.WEIGHT,
  HealthDataType.BODY_FAT_PERCENTAGE,
  HealthDataType.SLEEP_SESSION,
];

/// [HealthDataSource] backed by the `health` package (Health Connect on
/// Android). iOS and HealthKit are not set up yet, so the source reports
/// [HealthAvailability.unavailable] there.
///
/// Reads never throw for a missing permission: the plugin returns no data
/// then. Other platform errors are logged and read as no data, so a
/// failing Health Connect never breaks a screen.
class HealthConnectSource implements HealthDataSource {
  HealthConnectSource({Health? health}) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<HealthAvailability> availability() async {
    if (kIsWeb || !Platform.isAndroid) return HealthAvailability.unavailable;
    try {
      return switch (await _health.getHealthConnectSdkStatus()) {
        HealthConnectSdkStatus.sdkAvailable => HealthAvailability.available,
        HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
          HealthAvailability.updateRequired,
        _ => HealthAvailability.unavailable,
      };
    } catch (error) {
      debugPrint('Health Connect status failed: $error');
      return HealthAvailability.unavailable;
    }
  }

  @override
  Future<bool> hasWorkoutAccess() async {
    try {
      await _configure();
      return await _health.hasPermissions(const [HealthDataType.WORKOUT]) ??
          false;
    } catch (error) {
      debugPrint('Health Connect permission check failed: $error');
      return false;
    }
  }

  @override
  Future<bool> requestAccess() async {
    try {
      await _configure();
      final asked = await _health.requestAuthorization(healthReadTypes);
      // `asked` is true when any permission is granted. Eisn. needs the
      // workout one, so ask about that alone.
      return asked && await hasWorkoutAccess();
    } catch (error) {
      debugPrint('Health Connect permission request failed: $error');
      return false;
    }
  }

  @override
  Future<void> openInstall() => _health.installHealthConnect();

  @override
  Future<List<HealthWorkout>> workouts({
    required DateTime from,
    required DateTime to,
  }) async {
    final points = await _read(HealthDataType.WORKOUT, from, to);
    final workouts = <HealthWorkout>[];
    for (final point in points) {
      final heartRate = averageHeartRate(
        await _read(HealthDataType.HEART_RATE, point.dateFrom, point.dateTo),
      );
      final workout = workoutFromPoint(point, averageHeartRate: heartRate);
      if (workout != null) workouts.add(workout);
    }
    workouts.sort((a, b) => a.start.compareTo(b.start));
    return List.unmodifiable(workouts);
  }

  @override
  Future<List<WeightSample>> weights({
    required DateTime from,
    required DateTime to,
  }) async => _sorted(
    (await _read(HealthDataType.WEIGHT, from, to)).map(weightFromPoint),
    (s) => s.measuredAt,
  );

  @override
  Future<List<BodyFatSample>> bodyFat({
    required DateTime from,
    required DateTime to,
  }) async => _sorted(
    (await _read(
      HealthDataType.BODY_FAT_PERCENTAGE,
      from,
      to,
    )).map(bodyFatFromPoint),
    (s) => s.measuredAt,
  );

  @override
  Future<List<SleepSession>> sleep({
    required DateTime from,
    required DateTime to,
  }) async => _sorted(
    (await _read(HealthDataType.SLEEP_SESSION, from, to)).map(sleepFromPoint),
    (s) => s.end,
  );

  Future<List<HealthDataPoint>> _read(
    HealthDataType type,
    DateTime from,
    DateTime to,
  ) async {
    try {
      await _configure();
      return await _health.getHealthDataFromTypes(
        types: [type],
        startTime: from,
        endTime: to,
      );
    } catch (error) {
      debugPrint('Health Connect read of ${type.name} failed: $error');
      return const [];
    }
  }

  static List<T> _sorted<T extends Object>(
    Iterable<T?> items,
    DateTime Function(T) key,
  ) {
    final list = items.nonNulls.toList()
      ..sort((a, b) => key(a).compareTo(key(b)));
    return List.unmodifiable(list);
  }
}
