import 'dart:io';

import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:flutter_test/flutter_test.dart';

import 'local_time_zone.dart';

void main() {
  group('PlanDate', () {
    test('keeps year, month and day', () {
      final date = PlanDate(2026, 11, 18);
      expect(date.year, 2026);
      expect(date.month, 11);
      expect(date.day, 18);
    });

    test('rejects dates that do not exist instead of rolling over', () {
      expect(() => PlanDate(2026, 2, 29), throwsArgumentError);
      expect(() => PlanDate(2026, 13, 1), throwsArgumentError);
      expect(() => PlanDate(2026, 11, 0), throwsArgumentError);
      expect(PlanDate(2028, 2, 29).day, 29);
    });

    test('compares by value', () {
      expect(PlanDate(2026, 11, 18), PlanDate(2026, 11, 18));
      expect(PlanDate(2026, 11, 18).hashCode, PlanDate(2026, 11, 18).hashCode);
      expect(PlanDate(2026, 11, 18), isNot(PlanDate(2026, 11, 19)));
    });

    test('orders chronologically', () {
      final a = PlanDate(2026, 11, 30);
      final b = PlanDate(2026, 12, 1);
      expect(a.compareTo(b), lessThan(0));
      expect(b.compareTo(a), greaterThan(0));
      expect(a.compareTo(PlanDate(2026, 11, 30)), 0);
      expect(a.isBefore(b), isTrue);
      expect(b.isAfter(a), isTrue);
      expect(a.isAfter(a), isFalse);
      expect([PlanDate(2027, 1, 1), b, a]..sort(), [
        a,
        b,
        PlanDate(2027, 1, 1),
      ]);
    });

    test('weekday uses the DateTime constants, Monday is 1', () {
      expect(PlanDate(2026, 11, 30).weekday, DateTime.monday);
      expect(PlanDate(2026, 11, 20).weekday, DateTime.friday);
      expect(PlanDate(2026, 11, 22).weekday, DateTime.sunday);
    });

    test('addDays crosses month, year and DST boundaries by whole days', () {
      expect(PlanDate(2026, 11, 30).addDays(1), PlanDate(2026, 12, 1));
      expect(PlanDate(2026, 12, 31).addDays(1), PlanDate(2027, 1, 1));
      expect(PlanDate(2026, 12, 1).addDays(-1), PlanDate(2026, 11, 30));
      // Central Europe moves the clocks on 28.03.2027 and 31.10.2027.
      expect(PlanDate(2027, 3, 27).addDays(2), PlanDate(2027, 3, 29));
      expect(PlanDate(2027, 10, 30).addDays(2), PlanDate(2027, 11, 1));
    });

    test('daysUntil counts whole calendar days', () {
      expect(PlanDate(2026, 11, 30).daysUntil(PlanDate(2026, 12, 7)), 7);
      expect(PlanDate(2026, 12, 7).daysUntil(PlanDate(2026, 11, 30)), -7);
      expect(PlanDate(2027, 3, 1).daysUntil(PlanDate(2027, 4, 1)), 31);
    });

    test('prints and parses yyyy-mm-dd', () {
      expect(PlanDate(2026, 3, 4).toString(), '2026-03-04');
      expect(PlanDate.parse('2026-03-04'), PlanDate(2026, 3, 4));
      expect(() => PlanDate.parse('2026-3-4'), throwsFormatException);
      expect(() => PlanDate.parse('2026-02-30'), throwsFormatException);
      expect(() => PlanDate.parse('2026-03-04T10:00'), throwsFormatException);
    });

    group('fromLocal', () {
      test('takes the calendar day of a local time', () {
        expect(
          PlanDate.fromLocal(DateTime(2026, 11, 20, 23, 59)),
          PlanDate(2026, 11, 20),
        );
      });

      // 00:30 on Friday local is still Thursday in UTC east of Greenwich
      // (the owner's phone is in Central Europe). Skipped where it cannot
      // bite; CI runs with TZ=Europe/Berlin.
      final fridayAfterMidnight = DateTime(2026, 11, 20, 0, 30);
      test('converts a UTC instant to local time before taking the day', () {
        final utc = fridayAfterMidnight.toUtc();
        expect(utc.day, 19, reason: 'precondition: UTC is still Thursday');
        expect(PlanDate.fromLocal(utc), PlanDate(2026, 11, 20));
        expect(PlanDate.fromLocal(utc).weekday, DateTime.friday);
      }, skip: skipUnlessEastOfUtc(fridayAfterMidnight));

      test('keeps the right day just before local midnight', () {
        final local = DateTime(2026, 11, 19, 23, 30);
        expect(PlanDate.fromLocal(local.toUtc()), PlanDate(2026, 11, 19));
      });
    });

    test(
      'the TZ variable set by CI is honoured',
      () {
        // Guards the CI setup: if the VM ignored TZ, the midnight
        // regression tests above would be skipped without anyone noticing.
        expect(DateTime(2026, 11, 20).timeZoneOffset, const Duration(hours: 1));
        expect(DateTime(2026, 7, 1).timeZoneOffset, const Duration(hours: 2));
      },
      skip: Platform.environment['TZ'] == 'Europe/Berlin'
          ? null
          : 'TZ is not Europe/Berlin',
    );

    test('toLocalDateTime is the local wall-clock time on that day', () {
      final date = PlanDate(2026, 11, 20);
      expect(date.toLocalDateTime(), DateTime(2026, 11, 20));
      expect(
        date.toLocalDateTime(hour: 7, minute: 15),
        DateTime(2026, 11, 20, 7, 15),
      );
      expect(date.toLocalDateTime().isUtc, isFalse);
      expect(PlanDate.fromLocal(date.toLocalDateTime(hour: 23)), date);
    });
  });
}
