import 'package:device_calendar_plus/device_calendar_plus.dart';

import '../domain/calendar_models.dart';
import 'calendar_gateway.dart';

/// [CalendarGateway] on the Android calendar provider, through the
/// `device_calendar_plus` plugin.
class DeviceCalendarGateway implements CalendarGateway {
  DeviceCalendarGateway([DeviceCalendar? plugin])
    : _plugin = plugin ?? DeviceCalendar.instance;

  final DeviceCalendar _plugin;

  @override
  Future<bool> hasAccess() async =>
      await _plugin.hasPermissions() == CalendarPermissionStatus.granted;

  @override
  Future<bool> requestAccess() async =>
      await _plugin.requestPermissions() == CalendarPermissionStatus.granted;

  @override
  Future<void> openAppSettings() => _plugin.openAppSettings();

  @override
  Future<List<CalendarInfo>> calendars() async => [
    for (final c in await _plugin.listCalendars())
      if (!c.hidden)
        CalendarInfo(
          id: c.id,
          name: c.name,
          accountName: c.accountType == 'LOCAL' ? null : c.accountName,
          isWritable: !c.readOnly,
          isPrimary: c.isPrimary,
        ),
  ];

  @override
  Future<String> createLocalCalendar(String name) =>
      _plugin.createCalendar(name: name);

  @override
  Future<List<({String eventId, BusyEvent event})>> events({
    required DateTime from,
    required DateTime to,
    List<String>? calendarIds,
  }) async => [
    for (final e in await _plugin.listEvents(
      from,
      to,
      calendarIds: calendarIds,
    ))
      (
        eventId: e.eventId,
        event: BusyEvent(
          calendarId: e.calendarId,
          title: e.title,
          start: e.startDate,
          end: e.endDate,
          description: e.description,
          isAllDay: e.isAllDay,
        ),
      ),
  ];

  @override
  Future<String> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required String description,
  }) => _plugin.createEvent(
    calendarId: calendarId,
    title: title,
    startDate: start,
    endDate: end,
    description: description,
  );

  @override
  Future<bool> updateEvent({
    required String eventId,
    required String title,
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      await _plugin.updateEvent(
        instanceId: eventId,
        title: title,
        startDate: start,
        endDate: end,
      );
      return true;
    } on DeviceCalendarException catch (e) {
      if (e.errorCode == DeviceCalendarError.notFound) return false;
      rethrow;
    }
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    try {
      await _plugin.deleteEvent(instanceId: eventId);
    } on DeviceCalendarException catch (e) {
      if (e.errorCode != DeviceCalendarError.notFound) rethrow;
    }
  }
}
