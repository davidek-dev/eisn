import 'package:eisn/core/time/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('startOfDay', () {
    test('drops the time of day', () {
      expect(
        startOfDay(DateTime(2026, 12, 17, 23, 59, 59)),
        DateTime(2026, 12, 17),
      );
    });

    test('keeps a date that is already at midnight', () {
      expect(startOfDay(DateTime(2026, 12, 17)), DateTime(2026, 12, 17));
    });
  });

  group('nextMidnight', () {
    test('is the start of the following day', () {
      expect(nextMidnight(DateTime(2026, 12, 17, 9)), DateTime(2026, 12, 18));
    });

    test('rolls over month and year ends', () {
      expect(nextMidnight(DateTime(2026, 12, 31, 23)), DateTime(2027));
    });

    test('is a full day ahead when it is exactly midnight', () {
      expect(nextMidnight(DateTime(2026, 12, 17)), DateTime(2026, 12, 18));
    });
  });
}
