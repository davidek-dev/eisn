import '../domain/planned_event.dart';
import '../domain/sync_diff.dart';
import 'calendar_event_repository.dart';
import 'calendar_gateway.dart';

/// What a sync did. Immutable.
final class SyncResult {
  const SyncResult({
    this.created = 0,
    this.updated = 0,
    this.deleted = 0,
    this.failed = 0,
    this.problem,
  });

  final int created;
  final int updated;
  final int deleted;

  /// Events that could not be written. They are tried again next sync.
  final int failed;

  /// Why nothing was synced, or null.
  final SyncProblem? problem;

  /// Events written or removed.
  int get changed => created + updated + deleted;
}

/// Why a sync did nothing.
enum SyncProblem {
  /// The calendar permission is missing.
  noAccess,

  /// The chosen calendar is gone or not writable any more.
  calendarUnavailable,
}

/// Brings the calendar in line with the plan.
///
/// Changes only events whose ids are stored in `calendar_events` and
/// that live in the chosen calendar; every other event stays untouched.
/// Runs one at a time, so a sync triggered while another runs waits.
class CalendarSyncService {
  CalendarSyncService({
    required CalendarGateway gateway,
    required CalendarEventRepository events,
  }) : _gateway = gateway,
       _events = events;

  final CalendarGateway _gateway;
  final CalendarEventRepository _events;

  Future<void> _queue = Future.value();

  /// Writes [desired] into the calendar [calendarId].
  ///
  /// [from] and [to] are the window the events were planned for; they let
  /// the sync notice events the user deleted in the calendar app. Never
  /// throws for a single failed event: it counts in [SyncResult.failed].
  Future<SyncResult> sync({
    required String calendarId,
    required List<PlannedEvent> desired,
    required DateTime from,
    required DateTime to,
  }) => _serialized(() => _sync(calendarId, desired, from, to));

  /// Deletes every event eisn. created, in whatever calendar it lives, and
  /// forgets it. Used when the user switches the sync off.
  Future<SyncResult> removeAll() => _serialized(() async {
    if (!await _gateway.hasAccess()) {
      return const SyncResult(problem: SyncProblem.noAccess);
    }
    var deleted = 0;
    var failed = 0;
    for (final row in await _events.all()) {
      try {
        await _gateway.deleteEvent(row.eventId);
        await _events.remove(row.key);
        deleted++;
      } on Object {
        failed++;
      }
    }
    return SyncResult(deleted: deleted, failed: failed);
  });

  Future<T> _serialized<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<SyncResult> _sync(
    String calendarId,
    List<PlannedEvent> desired,
    DateTime from,
    DateTime to,
  ) async {
    if (!await _gateway.hasAccess()) {
      return const SyncResult(problem: SyncProblem.noAccess);
    }
    final calendars = await _gateway.calendars();
    final target = calendars.where((c) => c.id == calendarId).firstOrNull;
    if (target == null || !target.isWritable) {
      return const SyncResult(problem: SyncProblem.calendarUnavailable);
    }

    final stored = await _events.all();
    Set<String>? existing;
    try {
      existing = {
        for (final e in await _gateway.events(
          from: from,
          to: to,
          calendarIds: [calendarId],
        ))
          e.eventId,
      };
    } on Object {
      existing = null;
    }
    final plan = diffEvents(
      desired: desired,
      stored: stored,
      calendarId: calendarId,
      existingEventIds: existing,
    );

    var created = 0;
    var updated = 0;
    var deleted = 0;
    var failed = 0;

    for (final row in plan.delete) {
      try {
        await _gateway.deleteEvent(row.eventId);
        await _events.remove(row.key);
        deleted++;
      } on Object {
        failed++;
      }
    }
    for (final change in plan.update) {
      try {
        final planned = change.planned;
        final found = await _gateway.updateEvent(
          eventId: change.stored.eventId,
          title: planned.title,
          start: planned.start,
          end: planned.end,
        );
        if (found) {
          await _events.put(
            StoredEvent(
              key: planned.key,
              eventId: change.stored.eventId,
              calendarId: calendarId,
              contentHash: planned.contentHash,
            ),
          );
          updated++;
        } else {
          await _create(planned, calendarId);
          created++;
        }
      } on Object {
        failed++;
      }
    }
    for (final planned in plan.create) {
      try {
        await _create(planned, calendarId);
        created++;
      } on Object {
        failed++;
      }
    }
    return SyncResult(
      created: created,
      updated: updated,
      deleted: deleted,
      failed: failed,
    );
  }

  Future<void> _create(PlannedEvent planned, String calendarId) async {
    final id = await _gateway.createEvent(
      calendarId: calendarId,
      title: planned.title,
      start: planned.start,
      end: planned.end,
      description: eventDescription(planned.key),
    );
    await _events.put(
      StoredEvent(
        key: planned.key,
        eventId: id,
        calendarId: calendarId,
        contentHash: planned.contentHash,
      ),
    );
  }
}
