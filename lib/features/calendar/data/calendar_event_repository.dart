import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/sync_diff.dart';

part 'calendar_event_repository.g.dart';

/// The events eisn. created in the calendar, in the `calendar_events`
/// table. The only record of which events eisn. may change.
class CalendarEventRepository {
  CalendarEventRepository(this._db);

  final AppDatabase _db;

  Future<List<StoredEvent>> all() async => List.unmodifiable([
    for (final r in await _db.select(_db.calendarEvents).get())
      StoredEvent(
        key: r.key,
        eventId: r.eventId,
        calendarId: r.calendarId,
        contentHash: r.contentHash,
      ),
  ]);

  /// Stores [event], replacing the row with the same key.
  Future<void> put(StoredEvent event) => _db
      .into(_db.calendarEvents)
      .insertOnConflictUpdate(
        CalendarEventsCompanion.insert(
          key: event.key,
          eventId: event.eventId,
          calendarId: event.calendarId,
          contentHash: event.contentHash,
        ),
      );

  /// Forgets the event with [key].
  Future<void> remove(String key) =>
      (_db.delete(_db.calendarEvents)..where((e) => e.key.equals(key))).go();
}

@riverpod
CalendarEventRepository calendarEventRepository(Ref ref) =>
    CalendarEventRepository(ref.watch(appDatabaseProvider));
