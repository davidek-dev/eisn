import 'calendar_models.dart';
import 'planned_event.dart';

/// A planned session that overlaps an event of the user's. Immutable.
final class CalendarConflict {
  const CalendarConflict({required this.planned, required this.busy});

  final PlannedEvent planned;
  final BusyEvent busy;
}

/// The overlaps of [planned] with [busy], ordered by the start of the
/// planned session.
///
/// Two events overlap when each starts before the other ends; touching
/// ends do not. All-day events and events eisn. created itself (see
/// [hasEventMarker]) are ignored. Nothing is moved or changed: the result
/// only tells.
List<CalendarConflict> findConflicts(
  List<PlannedEvent> planned,
  List<BusyEvent> busy,
) {
  final others = busy
      .where((b) => !b.isAllDay && !hasEventMarker(b.description))
      .toList();
  final sorted = [...planned]..sort((a, b) => a.start.compareTo(b.start));
  return List.unmodifiable([
    for (final p in sorted)
      for (final b in others)
        if (p.start.isBefore(b.end) && b.start.isBefore(p.end))
          CalendarConflict(planned: p, busy: b),
  ]);
}
