import 'package:eisn/features/health/data/health_point_mapping.dart';
import 'package:eisn/features/health/domain/health_workout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';

final _start = DateTime(2026, 12, 15, 7);
final _end = DateTime(2026, 12, 15, 7, 30);

HealthDataPoint _point(
  HealthDataType type,
  HealthValue value, {
  HealthDataUnit unit = HealthDataUnit.NO_UNIT,
  DateTime? from,
  DateTime? to,
}) => HealthDataPoint(
  uuid: 'uuid-${type.name}',
  value: value,
  type: type,
  unit: unit,
  dateFrom: from ?? _start,
  dateTo: to ?? _end,
  sourcePlatform: HealthPlatformType.googleHealthConnect,
  sourceDeviceId: 'device',
  sourceId: 'source',
  sourceName: 'test.source',
);

WorkoutHealthValue _workoutValue(
  HealthWorkoutActivityType type, {
  int? distance,
  HealthDataUnit? unit = HealthDataUnit.METER,
}) => WorkoutHealthValue(
  workoutActivityType: type,
  totalDistance: distance,
  totalDistanceUnit: unit,
);

HealthDataPoint _workout(
  HealthWorkoutActivityType type, {
  int? distance,
  HealthDataUnit? unit = HealthDataUnit.METER,
}) => _point(
  HealthDataType.WORKOUT,
  _workoutValue(type, distance: distance, unit: unit),
);

void main() {
  group('workoutKindOf', () {
    test('reads running and treadmill running as a run', () {
      expect(workoutKindOf(HealthWorkoutActivityType.RUNNING), WorkoutKind.run);
      expect(
        workoutKindOf(HealthWorkoutActivityType.RUNNING_TREADMILL),
        WorkoutKind.run,
      );
    });

    test('reads weight and strength training as strength', () {
      expect(
        workoutKindOf(HealthWorkoutActivityType.STRENGTH_TRAINING),
        WorkoutKind.strength,
      );
      expect(
        workoutKindOf(HealthWorkoutActivityType.WEIGHTLIFTING),
        WorkoutKind.strength,
      );
    });

    test('reads everything else as other, walking included', () {
      expect(
        workoutKindOf(HealthWorkoutActivityType.WALKING),
        WorkoutKind.other,
      );
      expect(workoutKindOf(HealthWorkoutActivityType.YOGA), WorkoutKind.other);
    });
  });

  group('workoutFromPoint', () {
    test('maps times, source, distance and heart rate', () {
      final workout = workoutFromPoint(
        _workout(HealthWorkoutActivityType.RUNNING, distance: 4200),
        averageHeartRate: 152,
      );

      expect(workout, isNotNull);
      expect(workout!.uuid, 'uuid-WORKOUT');
      expect(workout.start, _start);
      expect(workout.end, _end);
      expect(workout.kind, WorkoutKind.run);
      expect(workout.sourceName, 'test.source');
      expect(workout.distanceMeters, 4200);
      expect(workout.averageHeartRate, 152);
    });

    test('reads a distance of zero as unknown', () {
      final workout = workoutFromPoint(
        _workout(HealthWorkoutActivityType.RUNNING, distance: 0),
      );

      expect(workout!.distanceMeters, isNull);
    });

    test('reads a missing distance as unknown', () {
      final workout = workoutFromPoint(
        _workout(HealthWorkoutActivityType.RUNNING),
      );

      expect(workout!.distanceMeters, isNull);
    });

    test('converts miles to metres', () {
      final workout = workoutFromPoint(
        _workout(
          HealthWorkoutActivityType.RUNNING,
          distance: 3,
          unit: HealthDataUnit.MILE,
        ),
      );

      expect(workout!.distanceMeters, 4828);
    });

    test('ignores a point that is not a workout', () {
      final point = _point(
        HealthDataType.WEIGHT,
        NumericHealthValue(numericValue: 70),
      );

      expect(workoutFromPoint(point), isNull);
    });
  });

  group('averageHeartRate', () {
    HealthDataPoint rate(num bpm) => _point(
      HealthDataType.HEART_RATE,
      NumericHealthValue(numericValue: bpm),
    );

    test('is the rounded mean of the samples', () {
      expect(averageHeartRate([rate(140), rate(151), rate(160)]), 150);
    });

    test('is null without samples', () {
      expect(averageHeartRate(const []), isNull);
    });

    test('skips samples without a value', () {
      expect(averageHeartRate([rate(0), rate(120)]), 120);
    });
  });

  group('body and sleep', () {
    test('maps a weight sample', () {
      final sample = weightFromPoint(
        _point(HealthDataType.WEIGHT, NumericHealthValue(numericValue: 71.4)),
      );

      expect(sample!.kilograms, 71.4);
      expect(sample.measuredAt, _start);
    });

    test('maps a body fat sample', () {
      final sample = bodyFatFromPoint(
        _point(
          HealthDataType.BODY_FAT_PERCENTAGE,
          NumericHealthValue(numericValue: 18.5),
        ),
      );

      expect(sample!.percent, 18.5);
    });

    test('ignores a point of another type', () {
      final steps = _point(
        HealthDataType.STEPS,
        NumericHealthValue(numericValue: 10),
      );

      expect(weightFromPoint(steps), isNull);
      expect(bodyFatFromPoint(steps), isNull);
      expect(sleepFromPoint(steps), isNull);
    });

    test('maps a sleep session to its start and end', () {
      final night = _point(
        HealthDataType.SLEEP_SESSION,
        NumericHealthValue(numericValue: 450),
        from: DateTime(2026, 12, 14, 23),
        to: DateTime(2026, 12, 15, 6, 30),
      );

      final session = sleepFromPoint(night);

      expect(session!.duration, const Duration(hours: 7, minutes: 30));
    });

    test('drops a sleep session without length', () {
      final empty = _point(
        HealthDataType.SLEEP_SESSION,
        NumericHealthValue(numericValue: 0),
        to: _start,
      );

      expect(sleepFromPoint(empty), isNull);
    });
  });
}
