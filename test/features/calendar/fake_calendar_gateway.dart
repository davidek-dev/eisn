import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/database/database_provider.dart';
import 'package:eisn/features/calendar/data/calendar_gateway.dart';
import 'package:eisn/features/calendar/data/calendar_gateway_provider.dart';
import 'package:eisn/features/calendar/domain/calendar_models.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Overrides that keep tests of screens that contain the calendar section
/// off the real database and calendar: an in-memory database and a fake
/// gateway without access.
List<Override> calendarTestOverrides() => [
  appDatabaseProvider.overrideWith((ref) {
    final db = AppDatabase(NativeDatabase.memory());
    ref.onDispose(db.close);
    return db;
  }),
  calendarGatewayProvider.overrideWithValue(FakeCalendarGateway(access: false)),
];

/// In-memory [CalendarGateway] for tests. No platform calls.
class FakeCalendarGateway implements CalendarGateway {
  FakeCalendarGateway({
    this.access = true,
    this.grantOnRequest = true,
    List<CalendarInfo>? calendarList,
  }) : calendarList = calendarList ?? [defaultCalendar];

  static const defaultCalendar = CalendarInfo(
    id: 'cal-1',
    name: 'david@example.com',
    accountName: 'david@example.com',
    isWritable: true,
    isPrimary: true,
  );

  bool access;
  bool grantOnRequest;
  List<CalendarInfo> calendarList;

  /// Every event in the fake calendar, by id. Includes foreign ones.
  final Map<
    String,
    ({
      String calendarId,
      String title,
      DateTime start,
      DateTime end,
      String? description,
    })
  >
  stored = {};

  /// Calls that changed or removed an event, as `update:<id>` or `delete:<id>`.
  final List<String> writes = [];

  int requestCount = 0;
  int settingsOpened = 0;
  bool failEvents = false;
  var _next = 0;

  /// Adds an event as if it came from another app and returns its id.
  String addForeign({
    required String title,
    required DateTime start,
    required DateTime end,
    String calendarId = 'cal-1',
    String? description,
  }) {
    final id = 'foreign-${_next++}';
    stored[id] = (
      calendarId: calendarId,
      title: title,
      start: start,
      end: end,
      description: description,
    );
    return id;
  }

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<bool> requestAccess() async {
    requestCount++;
    if (grantOnRequest) access = true;
    return access;
  }

  @override
  Future<void> openAppSettings() async => settingsOpened++;

  @override
  Future<List<CalendarInfo>> calendars() async => calendarList;

  @override
  Future<String> createLocalCalendar(String name) async {
    final calendar = CalendarInfo(
      id: 'local-${_next++}',
      name: name,
      isWritable: true,
    );
    calendarList = [...calendarList, calendar];
    return calendar.id;
  }

  @override
  Future<List<({String eventId, BusyEvent event})>> events({
    required DateTime from,
    required DateTime to,
    List<String>? calendarIds,
  }) async {
    if (failEvents) throw StateError('events failed');
    return [
      for (final e in stored.entries)
        if ((calendarIds == null || calendarIds.contains(e.value.calendarId)) &&
            e.value.start.isBefore(to) &&
            e.value.end.isAfter(from))
          (
            eventId: e.key,
            event: BusyEvent(
              calendarId: e.value.calendarId,
              title: e.value.title,
              start: e.value.start,
              end: e.value.end,
              description: e.value.description,
            ),
          ),
    ];
  }

  @override
  Future<String> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required String description,
  }) async {
    final id = 'event-${_next++}';
    stored[id] = (
      calendarId: calendarId,
      title: title,
      start: start,
      end: end,
      description: description,
    );
    return id;
  }

  @override
  Future<bool> updateEvent({
    required String eventId,
    required String title,
    required DateTime start,
    required DateTime end,
  }) async {
    final old = stored[eventId];
    if (old == null) return false;
    writes.add('update:$eventId');
    stored[eventId] = (
      calendarId: old.calendarId,
      title: title,
      start: start,
      end: end,
      description: old.description,
    );
    return true;
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    writes.add('delete:$eventId');
    stored.remove(eventId);
  }
}
