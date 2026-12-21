import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PainLevel', () {
    test('parses its stored name and rejects unknown names', () {
      for (final level in PainLevel.values) {
        expect(PainLevel.parse(level.name), level);
      }
      expect(() => PainLevel.parse('purple'), throwsArgumentError);
    });

    test('only red means stop', () {
      expect(PainLevel.green.meansStop, isFalse);
      expect(PainLevel.amber.meansStop, isFalse);
      expect(PainLevel.red.meansStop, isTrue);
    });
  });

  group('LogOutcome', () {
    test('parses its stored name and rejects unknown names', () {
      for (final outcome in LogOutcome.values) {
        expect(LogOutcome.parse(outcome.name), outcome);
      }
      expect(() => LogOutcome.parse('later'), throwsArgumentError);
    });
  });

  group('TrainingLog', () {
    test('needs only an outcome', () {
      const log = TrainingLog(outcome: LogOutcome.skipped);

      expect(log.feel, isNull);
      expect(log.pain, isNull);
      expect(log.isDone, isFalse);
    });

    test('accepts values at the edges of the allowed ranges', () {
      expect(
        () => const TrainingLog(
          outcome: LogOutcome.done,
          feel: TrainingLog.feelMin,
          sleepHours: 0,
          distanceMeters: 0,
          durationMinutes: 0,
        ),
        returnsNormally,
      );
      expect(
        () => TrainingLog(
          outcome: LogOutcome.done,
          feel: TrainingLog.feelMax,
          sleepHours: TrainingLog.sleepHoursMax,
          durationMinutes: TrainingLog.durationMinutesMax,
          note: 'x' * TrainingLog.noteMaxLength,
        ),
        returnsNormally,
      );
    });

    test('rejects values outside the allowed ranges', () {
      for (final build in <TrainingLog Function()>[
        () => TrainingLog(outcome: LogOutcome.done, feel: 0),
        () => TrainingLog(outcome: LogOutcome.done, feel: 11),
        () => TrainingLog(outcome: LogOutcome.done, sleepHours: -1),
        () => TrainingLog(outcome: LogOutcome.done, sleepHours: 24.5),
        () => TrainingLog(outcome: LogOutcome.done, sleepHours: double.nan),
        () => TrainingLog(outcome: LogOutcome.done, distanceMeters: -1),
        () => TrainingLog(outcome: LogOutcome.done, durationMinutes: -1),
        () => TrainingLog(
          outcome: LogOutcome.done,
          distanceMeters: TrainingLog.distanceMetersMax + 1,
        ),
        () =>
            TrainingLog(outcome: LogOutcome.done, durationMinutes: 24 * 60 + 1),
        () => TrainingLog(
          outcome: LogOutcome.done,
          note: 'x' * (TrainingLog.noteMaxLength + 1),
        ),
      ]) {
        expect(build, throwsA(isA<AssertionError>()));
      }
    });

    test('compares by value', () {
      const a = TrainingLog(
        outcome: LogOutcome.done,
        feel: 7,
        pain: PainLevel.amber,
        note: 'tight calf',
      );
      const b = TrainingLog(
        outcome: LogOutcome.done,
        feel: 7,
        pain: PainLevel.amber,
        note: 'tight calf',
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == const TrainingLog(outcome: LogOutcome.done), isFalse);
    });

    test('withOutcome changes only the outcome', () {
      const log = TrainingLog(
        outcome: LogOutcome.done,
        feel: 6,
        sleepHours: 7.5,
        pain: PainLevel.amber,
        note: 'tight',
        distanceMeters: 4200,
        durationMinutes: 39,
      );

      final skipped = log.withOutcome(LogOutcome.skipped);

      expect(skipped.outcome, LogOutcome.skipped);
      expect(skipped.withOutcome(LogOutcome.done), log);
    });
  });
}
