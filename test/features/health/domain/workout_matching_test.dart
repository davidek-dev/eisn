import 'package:eisn/features/health/domain/health_workout.dart';
import 'package:eisn/features/health/domain/workout_matching.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:flutter_test/flutter_test.dart';

HealthWorkout _workout(
  String uuid,
  DateTime start, {
  int minutes = 30,
  WorkoutKind kind = WorkoutKind.run,
}) => HealthWorkout(
  uuid: uuid,
  start: start,
  end: start.add(Duration(minutes: minutes)),
  kind: kind,
  sourceName: 'test.source',
);

PlannedSession _planned(int day, {SessionKind kind = SessionKind.run}) =>
    PlannedSession(date: PlanDate(2026, 12, day), kind: kind);

void main() {
  group('matchWorkouts', () {
    test('pairs a run with the planned run of the same day', () {
      final run = _workout('a', DateTime(2026, 12, 15, 7));
      final result = matchWorkouts([_planned(15)], [run]);

      expect(result.matches, hasLength(1));
      expect(result.matches.single.workout, run);
      expect(result.matches.single.isMatched, isTrue);
      expect(result.unmatched, isEmpty);
    });

    test('leaves the planned session open when nothing was recorded', () {
      final result = matchWorkouts([_planned(15)], const []);

      expect(result.matches.single.workout, isNull);
      expect(result.matches.single.isMatched, isFalse);
    });

    test('does not pair a workout of another day', () {
      final run = _workout('a', DateTime(2026, 12, 16, 7));
      final result = matchWorkouts([_planned(15)], [run]);

      expect(result.matches.single.workout, isNull);
      expect(result.unmatched, [run]);
    });

    test('does not pair a workout of another type', () {
      final bike = _workout(
        'a',
        DateTime(2026, 12, 15, 7),
        kind: WorkoutKind.other,
      );
      final result = matchWorkouts([_planned(15)], [bike]);

      expect(result.matches.single.workout, isNull);
      expect(result.unmatched, [bike]);
    });

    test('pairs strength with strength and run with run on one day', () {
      final run = _workout('run', DateTime(2026, 12, 15, 7));
      final lift = _workout(
        'lift',
        DateTime(2026, 12, 15, 18),
        kind: WorkoutKind.strength,
      );
      final result = matchWorkouts(
        [_planned(15), _planned(15, kind: SessionKind.strength)],
        [lift, run],
      );

      expect(result.matches[0].workout, run);
      expect(result.matches[1].workout, lift);
      expect(result.unmatched, isEmpty);
    });

    test('takes the longest workout when several fit and keeps the rest', () {
      final short = _workout('short', DateTime(2026, 12, 15, 7), minutes: 10);
      final long = _workout('long', DateTime(2026, 12, 15, 18), minutes: 40);
      final result = matchWorkouts([_planned(15)], [short, long]);

      expect(result.matches.single.workout, long);
      expect(result.unmatched, [short]);
    });

    test('breaks a tie on duration with the earlier start', () {
      final late = _workout('late', DateTime(2026, 12, 15, 18));
      final early = _workout('early', DateTime(2026, 12, 15, 7));
      final result = matchWorkouts([_planned(15)], [late, early]);

      expect(result.matches.single.workout, early);
    });

    test('uses a workout for one planned session only', () {
      final run = _workout('a', DateTime(2026, 12, 15, 7));
      final result = matchWorkouts([_planned(15), _planned(15)], [run]);

      expect(result.matches[0].workout, run);
      expect(result.matches[1].workout, isNull);
    });

    test('reads the day in local time, not in UTC', () {
      // 23:30 local on the 15th is the 15th, whatever the zone offset.
      final late = _workout('a', DateTime(2026, 12, 15, 23, 30));
      final result = matchWorkouts([_planned(15)], [late.copyUtc()]);

      expect(result.matches.single.workout, isNotNull);
    });

    test('keeps the planned order in the result', () {
      final result = matchWorkouts([_planned(17), _planned(15)], const []);

      expect(result.matches.map((m) => m.planned.date.day), [17, 15]);
    });
  });
}

extension on HealthWorkout {
  /// The same instants as UTC values, as a plugin may deliver them.
  HealthWorkout copyUtc() => HealthWorkout(
    uuid: uuid,
    start: start.toUtc(),
    end: end.toUtc(),
    kind: kind,
    sourceName: sourceName,
  );
}
