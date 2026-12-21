/// A calendar on the phone that events can live in. Immutable.
final class CalendarInfo {
  const CalendarInfo({
    required this.id,
    required this.name,
    required this.isWritable,
    this.accountName,
    this.isPrimary = false,
  });

  final String id;
  final String name;

  /// The account the calendar belongs to, for example a Google address.
  /// Null for a calendar that exists only on the phone.
  final String? accountName;

  /// Whether the user can add events to it.
  final bool isWritable;

  /// Whether the provider marks it as the main calendar of its account.
  final bool isPrimary;

  @override
  bool operator ==(Object other) =>
      other is CalendarInfo &&
      other.id == id &&
      other.name == name &&
      other.accountName == accountName &&
      other.isWritable == isWritable &&
      other.isPrimary == isPrimary;

  @override
  int get hashCode => Object.hash(id, name, accountName, isWritable, isPrimary);
}

/// An event that is already in some calendar, read to find overlaps with
/// the plan. Immutable.
final class BusyEvent {
  const BusyEvent({
    required this.calendarId,
    required this.title,
    required this.start,
    required this.end,
    this.description,
    this.isAllDay = false,
  });

  final String calendarId;
  final String title;
  final DateTime start;
  final DateTime end;
  final String? description;

  /// All-day events (birthdays, holidays) do not block a time of day.
  final bool isAllDay;
}
