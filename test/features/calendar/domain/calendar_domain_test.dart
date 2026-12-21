import 'package:eisn/features/calendar/domain/calendar_choice.dart';
import 'package:eisn/features/calendar/domain/calendar_models.dart';
import 'package:eisn/features/calendar/domain/calendar_settings.dart';
import 'package:eisn/features/calendar/domain/conflicts.dart';
import 'package:eisn/features/calendar/domain/planned_event.dart';
import 'package:eisn/features/calendar/domain/sync_diff.dart';
import 'package:flutter_test/flutter_test.dart';

PlannedEvent planned(String key, {String title = 'run', int hour = 7}) =>
    PlannedEvent(
      key: key,
      title: title,
      start: DateTime(2026, 12, 22, hour),
      end: DateTime(2026, 12, 22, hour, 30),
    );

StoredEvent stored(PlannedEvent p, {String id = 'e1', String cal = 'c1'}) =>
    StoredEvent(
      key: p.key,
      eventId: id,
      calendarId: cal,
      contentHash: p.contentHash,
    );

BusyEvent busy(int startHour, int endHour, {bool allDay = false, String? d}) =>
    BusyEvent(
      calendarId: 'c1',
      title: 'meeting',
      start: DateTime(2026, 12, 22, startHour),
      end: DateTime(2026, 12, 22, endHour),
      isAllDay: allDay,
      description: d,
    );

void main() {
  group('settings', () {
    test('are off, without calendar and at 07:00 by default', () {
      const s = CalendarSettings();
      expect(s.enabled, isFalse);
      expect(s.isActive, isFalse);
      expect(s.startMinutes, 420);
    });

    test('are active only when on and a calendar is chosen', () {
      expect(const CalendarSettings(enabled: true).isActive, isFalse);
      expect(
        const CalendarSettings(enabled: true, calendarId: 'c').isActive,
        isTrue,
      );
    });
  });

  group('suggestCalendar', () {
    const local = CalendarInfo(id: 'l', name: 'eisn.', isWritable: true);
    const google = CalendarInfo(
      id: 'g',
      name: 'me',
      accountName: 'me@x.com',
      isWritable: true,
      isPrimary: true,
    );
    const other = CalendarInfo(
      id: 'o',
      name: 'work',
      accountName: 'me@x.com',
      isWritable: true,
    );
    const readOnly = CalendarInfo(
      id: 'r',
      name: 'holidays',
      accountName: 'me@x.com',
      isWritable: false,
      isPrimary: true,
    );

    test('prefers the primary calendar of an account', () {
      expect(suggestCalendar([local, other, google, readOnly])?.id, 'g');
    });

    test('falls back to an account calendar, then to any writable one', () {
      expect(suggestCalendar([local, other])?.id, 'o');
      expect(suggestCalendar([readOnly, local])?.id, 'l');
    });

    test('suggests nothing when nothing is writable', () {
      expect(suggestCalendar([readOnly]), isNull);
      expect(suggestCalendar(const []), isNull);
    });
  });

  group('PlannedEvent', () {
    test('hash changes with title and times only', () {
      final a = planned('k');
      expect(a.contentHash, planned('k').contentHash);
      expect(a.contentHash, isNot(planned('k', title: 'x').contentHash));
      expect(a.contentHash, isNot(planned('k', hour: 8).contentHash));
    });

    test('marker is recognised', () {
      expect(hasEventMarker(eventDescription('k')), isTrue);
      expect(hasEventMarker('my notes'), isFalse);
      expect(hasEventMarker(null), isFalse);
    });
  });

  group('diffEvents', () {
    test('creates events that are not stored', () {
      final plan = diffEvents(
        desired: [planned('a')],
        stored: const [],
        calendarId: 'c1',
      );
      expect(plan.create, [planned('a')]);
      expect(plan.update, isEmpty);
      expect(plan.delete, isEmpty);
    });

    test('keeps unchanged, updates changed, deletes unwanted', () {
      final a = planned('a');
      final b = planned('b');
      final plan = diffEvents(
        desired: [a, planned('b', hour: 9)],
        stored: [
          stored(a, id: 'ea'),
          stored(b, id: 'eb'),
          stored(planned('c'), id: 'ec'),
        ],
        calendarId: 'c1',
      );
      expect(plan.unchanged, 1);
      expect(plan.update.single.stored.eventId, 'eb');
      expect(plan.delete.single.eventId, 'ec');
      expect(plan.create, isEmpty);
    });

    test('creates again an event the user deleted in the calendar app', () {
      final a = planned('a');
      final plan = diffEvents(
        desired: [a],
        stored: [stored(a, id: 'gone')],
        calendarId: 'c1',
        existingEventIds: {'other'},
      );
      expect(plan.create, [a]);
      expect(plan.update, isEmpty);
    });

    test('assumes stored events exist when they could not be read', () {
      final a = planned('a');
      final plan = diffEvents(
        desired: [a],
        stored: [stored(a)],
        calendarId: 'c1',
      );
      expect(plan.isEmpty, isTrue);
    });

    test('moves events when another calendar is chosen', () {
      final a = planned('a');
      final plan = diffEvents(
        desired: [a],
        stored: [stored(a, cal: 'old')],
        calendarId: 'c1',
      );
      expect(plan.delete.single.calendarId, 'old');
      expect(plan.create, [a]);
    });
  });

  group('findConflicts', () {
    test('finds overlaps and ignores touching ends', () {
      final p = planned('a'); // 07:00 to 07:30
      final result = findConflicts(
        [p],
        [
          BusyEvent(
            calendarId: 'c1',
            title: 'x',
            start: DateTime(2026, 12, 22, 7, 15),
            end: DateTime(2026, 12, 22, 8),
          ),
          BusyEvent(
            calendarId: 'c1',
            title: 'touch',
            start: DateTime(2026, 12, 22, 7, 30),
            end: DateTime(2026, 12, 22, 8),
          ),
          busy(5, 7),
        ],
      );
      expect(result.map((c) => c.busy.title), ['x']);
    });

    test('ignores all-day events and the events eisn. wrote itself', () {
      expect(
        findConflicts(
          [planned('a')],
          [busy(0, 23, allDay: true), busy(6, 9, d: eventDescription('a'))],
        ),
        isEmpty,
      );
    });
  });
}
