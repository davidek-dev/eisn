import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/calendar/data/calendar_event_repository.dart';
import 'package:eisn/features/calendar/data/calendar_settings_repository.dart';
import 'package:eisn/features/calendar/data/calendar_sync_service.dart';
import 'package:eisn/features/calendar/domain/calendar_models.dart';
import 'package:eisn/features/calendar/domain/calendar_settings.dart';
import 'package:eisn/features/calendar/domain/planned_event.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_calendar_gateway.dart';

PlannedEvent planned(String key, {String title = 'run', int hour = 7}) =>
    PlannedEvent(
      key: key,
      title: title,
      start: DateTime(2026, 12, 22, hour),
      end: DateTime(2026, 12, 22, hour, 30),
    );

void main() {
  late AppDatabase db;
  late FakeCalendarGateway gateway;
  late CalendarEventRepository events;
  late CalendarSyncService service;
  final from = DateTime(2026, 12, 21);
  final to = DateTime(2026, 12, 28);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    gateway = FakeCalendarGateway();
    events = CalendarEventRepository(db);
    service = CalendarSyncService(gateway: gateway, events: events);
  });

  tearDown(() => db.close());

  Future<SyncResult> sync(List<PlannedEvent> desired, {String id = 'cal-1'}) =>
      service.sync(calendarId: id, desired: desired, from: from, to: to);

  test('creates events with the marker and remembers them', () async {
    final result = await sync([planned('a'), planned('b', hour: 9)]);

    expect(result.created, 2);
    expect(gateway.stored, hasLength(2));
    expect(
      gateway.stored.values.every(
        (e) => e.description!.startsWith(eventMarkerPrefix),
      ),
      isTrue,
    );
    expect((await events.all()).map((e) => e.key), ['a', 'b']);
  });

  test('a second sync with the same plan changes nothing', () async {
    await sync([planned('a')]);
    final result = await sync([planned('a')]);

    expect(result.changed, 0);
    expect(gateway.stored, hasLength(1));
    expect(gateway.writes, isEmpty);
  });

  test('updates a changed event in place', () async {
    await sync([planned('a')]);
    final id = (await events.all()).single.eventId;

    final result = await sync([planned('a', hour: 18)]);

    expect(result.updated, 1);
    expect(gateway.stored[id]!.start, DateTime(2026, 12, 22, 18));
    expect(gateway.stored, hasLength(1));
  });

  test('deletes events the plan no longer has', () async {
    await sync([planned('a'), planned('b')]);

    final result = await sync([planned('a')]);

    expect(result.deleted, 1);
    expect(gateway.stored, hasLength(1));
    expect((await events.all()).map((e) => e.key), ['a']);
  });

  test('creates again an event the user deleted in the calendar app', () async {
    await sync([planned('a')]);
    final oldId = (await events.all()).single.eventId;
    gateway.stored.remove(oldId);

    final result = await sync([planned('a')]);

    expect(result.created, 1);
    expect(gateway.stored, hasLength(1));
    expect((await events.all()).single.eventId, isNot(oldId));
  });

  test('never touches events it did not create', () async {
    final foreign = gateway.addForeign(
      title: 'dentist',
      start: DateTime(2026, 12, 22, 7),
      end: DateTime(2026, 12, 22, 8),
    );
    final lookalike = gateway.addForeign(
      title: 'eisn. main run',
      start: DateTime(2026, 12, 22, 7),
      end: DateTime(2026, 12, 22, 8),
      description: eventDescription('2026-12-22:run'),
    );

    await sync([planned('2026-12-22:run')]);
    await sync([planned('2026-12-22:run', hour: 9)]);
    await sync(const []);
    await service.removeAll();

    expect(gateway.stored.keys, containsAll([foreign, lookalike]));
    expect(gateway.stored, hasLength(2));
    expect(gateway.writes.where((w) => w.contains('foreign')), isEmpty);
  });

  test('does nothing without permission', () async {
    gateway.access = false;

    final result = await sync([planned('a')]);

    expect(result.problem, SyncProblem.noAccess);
    expect(gateway.stored, isEmpty);
  });

  test('does nothing when the calendar is gone or read only', () async {
    expect(
      (await sync([planned('a')], id: 'missing')).problem,
      SyncProblem.calendarUnavailable,
    );
    expect(gateway.stored, isEmpty);
  });

  test('moves events when another calendar is chosen', () async {
    await sync([planned('a')]);
    gateway.calendarList = [
      ...gateway.calendarList,
      const CalendarInfo(id: 'cal-2', name: 'other', isWritable: true),
    ];

    await sync([planned('a')], id: 'cal-2');

    expect(gateway.stored.values.single.calendarId, 'cal-2');
    expect((await events.all()).single.calendarId, 'cal-2');
  });

  test('still syncs when existing events cannot be read', () async {
    await sync([planned('a')]);
    gateway.failEvents = true;

    final result = await sync([planned('a'), planned('b')]);

    expect(result.created, 1);
    expect(result.failed, 0);
  });

  test('removeAll deletes only stored events and forgets them', () async {
    await sync([planned('a'), planned('b')]);
    final foreign = gateway.addForeign(
      title: 'x',
      start: DateTime(2026, 12, 22, 7),
      end: DateTime(2026, 12, 22, 8),
    );

    final result = await service.removeAll();

    expect(result.deleted, 2);
    expect(gateway.stored.keys, [foreign]);
    expect(await events.all(), isEmpty);
  });

  group('settings repository', () {
    test('defaults to off, no calendar, 07:00', () async {
      final s = await CalendarSettingsRepository(db).load();
      expect(s, const CalendarSettings());
    });

    test('stores and reads back, and removes the calendar id', () async {
      final repo = CalendarSettingsRepository(db);
      const settings = CalendarSettings(
        enabled: true,
        calendarId: 'cal-1',
        startMinutes: 18 * 60 + 30,
      );
      await repo.save(settings);
      expect(await repo.load(), settings);

      await repo.save(const CalendarSettings(enabled: true));
      expect((await repo.load()).calendarId, isNull);
    });

    test('falls back to 07:00 for a corrupt start time', () async {
      final repo = CalendarSettingsRepository(db);
      await repo.save(const CalendarSettings());
      await db
          .into(db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: CalendarSettingsRepository.startMinutesKey,
              value: '99999',
            ),
          );
      expect((await repo.load()).startMinutes, defaultStartMinutes);
    });
  });
}
