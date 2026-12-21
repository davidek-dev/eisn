/// Minutes after midnight of the default start time, 07:00.
const int defaultStartMinutes = 7 * 60;

/// What the user chose for the calendar sync. Immutable.
final class CalendarSettings {
  const CalendarSettings({
    this.enabled = false,
    this.calendarId,
    this.startMinutes = defaultStartMinutes,
  });

  /// Off until the user switches it on.
  final bool enabled;

  /// The calendar the events go into. Null until one is chosen.
  final String? calendarId;

  /// Start of every planned session, in minutes after midnight.
  final int startMinutes;

  /// Whether a sync has a calendar to write to.
  bool get isActive => enabled && calendarId != null;

  CalendarSettings copyWith({
    bool? enabled,
    String? calendarId,
    int? startMinutes,
  }) => CalendarSettings(
    enabled: enabled ?? this.enabled,
    calendarId: calendarId ?? this.calendarId,
    startMinutes: startMinutes ?? this.startMinutes,
  );

  @override
  bool operator ==(Object other) =>
      other is CalendarSettings &&
      other.enabled == enabled &&
      other.calendarId == calendarId &&
      other.startMinutes == startMinutes;

  @override
  int get hashCode => Object.hash(enabled, calendarId, startMinutes);
}
