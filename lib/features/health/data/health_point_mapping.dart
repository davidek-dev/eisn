import 'package:health/health.dart';

import '../domain/body_and_sleep.dart';
import '../domain/health_workout.dart';

/// Converts the plugin's data points into eisn.'s own models. Kept apart
/// from the plugin calls so it can be tested with plain data points.

/// The coarse [WorkoutKind] of a Health Connect activity type.
WorkoutKind workoutKindOf(HealthWorkoutActivityType type) => switch (type) {
  HealthWorkoutActivityType.RUNNING ||
  HealthWorkoutActivityType.RUNNING_TREADMILL => WorkoutKind.run,
  HealthWorkoutActivityType.STRENGTH_TRAINING ||
  HealthWorkoutActivityType.WEIGHTLIFTING ||
  HealthWorkoutActivityType.TRADITIONAL_STRENGTH_TRAINING ||
  HealthWorkoutActivityType.FUNCTIONAL_STRENGTH_TRAINING =>
    WorkoutKind.strength,
  _ => WorkoutKind.other,
};

/// The workout of [point], or null when [point] is not a workout.
///
/// [averageHeartRate] is computed by the caller from the heart rate samples
/// recorded during the workout.
HealthWorkout? workoutFromPoint(
  HealthDataPoint point, {
  int? averageHeartRate,
}) {
  final value = point.value;
  if (value is! WorkoutHealthValue) return null;
  return HealthWorkout(
    uuid: point.uuid,
    start: point.dateFrom,
    end: point.dateTo,
    kind: workoutKindOf(value.workoutActivityType),
    sourceName: point.sourceName,
    distanceMeters: _meters(value),
    averageHeartRate: averageHeartRate,
  );
}

/// Distance in metres. The plugin reports 0 when the source gave none, so a
/// zero is read as unknown rather than as a run of no length.
int? _meters(WorkoutHealthValue value) {
  final distance = value.totalDistance;
  if (distance == null || distance <= 0) return null;
  return switch (value.totalDistanceUnit) {
    HealthDataUnit.METER || null => distance,
    HealthDataUnit.MILE => (distance * 1609.344).round(),
    _ => null,
  };
}

/// The mean of the heart rate samples in [points] in beats per minute,
/// rounded, or null when there are none.
int? averageHeartRate(Iterable<HealthDataPoint> points) {
  var sum = 0.0;
  var count = 0;
  for (final point in points) {
    final value = point.value;
    if (value is! NumericHealthValue || value.numericValue <= 0) continue;
    sum += value.numericValue;
    count++;
  }
  return count == 0 ? null : (sum / count).round();
}

/// The weight in [point], or null when it is not a weight sample.
WeightSample? weightFromPoint(HealthDataPoint point) {
  final value = point.value;
  if (point.type != HealthDataType.WEIGHT || value is! NumericHealthValue) {
    return null;
  }
  return WeightSample(
    measuredAt: point.dateFrom,
    kilograms: value.numericValue.toDouble(),
  );
}

/// The body fat in [point], or null when it is not a body fat sample.
BodyFatSample? bodyFatFromPoint(HealthDataPoint point) {
  final value = point.value;
  if (point.type != HealthDataType.BODY_FAT_PERCENTAGE ||
      value is! NumericHealthValue) {
    return null;
  }
  return BodyFatSample(
    measuredAt: point.dateFrom,
    percent: value.numericValue.toDouble(),
  );
}

/// The sleep session in [point], or null when it is not one or has no
/// length.
SleepSession? sleepFromPoint(HealthDataPoint point) {
  if (point.type != HealthDataType.SLEEP_SESSION) return null;
  if (!point.dateTo.isAfter(point.dateFrom)) return null;
  return SleepSession(start: point.dateFrom, end: point.dateTo);
}
