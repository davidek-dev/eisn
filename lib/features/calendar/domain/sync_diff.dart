import 'planned_event.dart';

/// An event eisn. created earlier, as stored in `calendar_events`.
/// Immutable.
final class StoredEvent {
  const StoredEvent({
    required this.key,
    required this.eventId,
    required this.calendarId,
    required this.contentHash,
  });

  final String key;
  final String eventId;
  final String calendarId;
  final String contentHash;
}

/// What a sync has to do to bring the calendar in line. Immutable.
final class SyncPlan {
  const SyncPlan({
    this.create = const [],
    this.update = const [],
    this.delete = const [],
    this.unchanged = 0,
  });

  /// Planned events without an event in the calendar.
  final List<PlannedEvent> create;

  /// Events whose title or times changed, with the stored row to rewrite.
  final List<({StoredEvent stored, PlannedEvent planned})> update;

  /// Stored events that are not wanted any more.
  final List<StoredEvent> delete;

  /// How many events are already right.
  final int unchanged;

  bool get isEmpty => create.isEmpty && update.isEmpty && delete.isEmpty;
}

/// Compares the [desired] events with the [stored] ones.
///
/// Only [stored] rows can be updated or deleted: an event that eisn. did
/// not create is never listed. A stored event of another calendar than
/// [calendarId] is deleted, and its planned event created again in
/// [calendarId]. A stored event whose id is not in [existingEventIds]
/// (the user deleted it in the calendar app) is created again.
/// [existingEventIds] is null when it could not be read; then every stored
/// event is taken to exist.
SyncPlan diffEvents({
  required List<PlannedEvent> desired,
  required List<StoredEvent> stored,
  required String calendarId,
  Set<String>? existingEventIds,
}) {
  final storedByKey = {for (final s in stored) s.key: s};
  final desiredKeys = {for (final d in desired) d.key};

  final create = <PlannedEvent>[];
  final update = <({StoredEvent stored, PlannedEvent planned})>[];
  final delete = <StoredEvent>[
    for (final s in stored)
      if (!desiredKeys.contains(s.key) || s.calendarId != calendarId) s,
  ];
  var unchanged = 0;

  for (final event in desired) {
    final row = storedByKey[event.key];
    if (row == null || row.calendarId != calendarId) {
      create.add(event);
    } else if (existingEventIds != null &&
        !existingEventIds.contains(row.eventId)) {
      create.add(event);
    } else if (row.contentHash != event.contentHash) {
      update.add((stored: row, planned: event));
    } else {
      unchanged++;
    }
  }
  return SyncPlan(
    create: List.unmodifiable(create),
    update: List.unmodifiable(update),
    delete: List.unmodifiable(delete),
    unchanged: unchanged,
  );
}
