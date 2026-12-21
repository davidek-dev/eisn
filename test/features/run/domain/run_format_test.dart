import 'package:eisn/features/run/domain/run_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRunClock', () {
    test('minutes and seconds', () {
      expect(formatRunClock(Duration.zero), '0:00');
      expect(formatRunClock(const Duration(seconds: 65)), '1:05');
      expect(formatRunClock(const Duration(minutes: 59, seconds: 59)), '59:59');
    });

    test('hours from one hour on', () {
      expect(formatRunClock(const Duration(hours: 1)), '1:00:00');
      expect(
        formatRunClock(const Duration(hours: 2, minutes: 3, seconds: 4)),
        '2:03:04',
      );
    });

    test('negative counts as zero', () {
      expect(formatRunClock(const Duration(seconds: -5)), '0:00');
    });
  });

  group('formatRunRemaining', () {
    test('rounds up so a block never shows 0:00 early', () {
      expect(formatRunRemaining(const Duration(milliseconds: 100)), '0:01');
      expect(formatRunRemaining(const Duration(milliseconds: 1500)), '0:02');
      expect(formatRunRemaining(const Duration(seconds: 90)), '1:30');
    });

    test('is 0:00 at or below zero', () {
      expect(formatRunRemaining(Duration.zero), '0:00');
      expect(formatRunRemaining(const Duration(seconds: -1)), '0:00');
    });
  });

  group('formatRunPace', () {
    test('seconds per km as m:ss', () {
      expect(formatRunPace(342), '5:42');
      expect(formatRunPace(299.6), '5:00');
      expect(formatRunPace(65), '1:05');
    });

    test('no value when unknown or standing still', () {
      expect(formatRunPace(null), runNoValue);
      expect(formatRunPace(3600), runNoValue);
      expect(formatRunPace(double.infinity), runNoValue);
      expect(formatRunPace(double.nan), runNoValue);
    });
  });

  test('formatRunDistanceKm uses two decimals', () {
    expect(formatRunDistanceKm(0), '0.00');
    expect(formatRunDistanceKm(3424), '3.42');
    expect(formatRunDistanceKm(-4), '0.00');
    expect(formatRunDistanceKm(12999), '13.00');
  });
}
