import 'calendar_models.dart';

/// The calendar to suggest first: the primary calendar of an account, else
/// any writable calendar with an account (a Google calendar), else any
/// writable one. Null when none is writable.
///
/// Calendars that are read only are never suggested. [calendars] come in
/// the provider's order, which decides between equals.
CalendarInfo? suggestCalendar(Iterable<CalendarInfo> calendars) {
  final writable = calendars.where((c) => c.isWritable).toList();
  return writable
          .where((c) => c.isPrimary && c.accountName != null)
          .firstOrNull ??
      writable.where((c) => c.accountName != null).firstOrNull ??
      writable.firstOrNull;
}
