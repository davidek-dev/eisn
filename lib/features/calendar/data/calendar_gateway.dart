import '../domain/calendar_models.dart';

/// Access to the calendar provider of the phone.
///
/// An interface so the app and tests do not depend on the plugin. A
/// gateway does not decide what may be changed: the sync service only
/// passes ids it stored itself.
abstract interface class CalendarGateway {
  /// Whether the user has allowed reading and writing calendars.
  Future<bool> hasAccess();

  /// Shows the system permission dialog. True when access was granted.
  Future<bool> requestAccess();

  /// Opens the system settings of the app, where a denied permission can be
  /// given again.
  Future<void> openAppSettings();

  /// The calendars on the phone, writable or not.
  Future<List<CalendarInfo>> calendars();

  /// Creates a calendar that exists only on this phone and returns its id.
  Future<String> createLocalCalendar(String name);

  /// Events that overlap [from] to [to] in the calendars [calendarIds], or
  /// in all calendars when null. Recurring events come as one entry per
  /// occurrence.
  Future<List<({String eventId, BusyEvent event})>> events({
    required DateTime from,
    required DateTime to,
    List<String>? calendarIds,
  });

  /// Creates an event and returns its id.
  Future<String> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required String description,
  });

  /// Rewrites title and times of the event [eventId]. False when the event
  /// does not exist any more.
  Future<bool> updateEvent({
    required String eventId,
    required String title,
    required DateTime start,
    required DateTime end,
  });

  /// Deletes the event [eventId]. Does nothing when it does not exist.
  Future<void> deleteEvent(String eventId);
}
