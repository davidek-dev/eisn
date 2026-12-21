import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/calendar_settings.dart';

part 'calendar_settings_repository.g.dart';

/// Reads and writes the calendar sync settings in the `app_settings`
/// table of the app database (ADR 0001).
class CalendarSettingsRepository {
  CalendarSettingsRepository(this._db);

  final AppDatabase _db;

  static const String enabledKey = 'calendar.enabled';
  static const String calendarIdKey = 'calendar.calendarId';
  static const String startMinutesKey = 'calendar.startMinutes';

  /// The stored settings. Sync off, no calendar and 07:00 where nothing is
  /// stored or a value is corrupt.
  Future<CalendarSettings> load() async {
    final rows =
        await (_db.select(_db.appSettings)..where(
              (s) => s.key.isIn([enabledKey, calendarIdKey, startMinutesKey]),
            ))
            .get();
    final values = {for (final r in rows) r.key: r.value};
    final minutes = int.tryParse(values[startMinutesKey] ?? '');
    return CalendarSettings(
      enabled: values[enabledKey] == 'true',
      calendarId: values[calendarIdKey],
      startMinutes: minutes != null && minutes >= 0 && minutes < 24 * 60
          ? minutes
          : defaultStartMinutes,
    );
  }

  /// Stores [settings]. A null calendar id removes the stored one.
  Future<void> save(CalendarSettings settings) => _db.transaction(() async {
    await _put(enabledKey, settings.enabled.toString());
    await _put(startMinutesKey, settings.startMinutes.toString());
    final id = settings.calendarId;
    if (id == null) {
      await (_db.delete(
        _db.appSettings,
      )..where((s) => s.key.equals(calendarIdKey))).go();
    } else {
      await _put(calendarIdKey, id);
    }
  });

  Future<void> _put(String key, String value) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );
}

@riverpod
CalendarSettingsRepository calendarSettingsRepository(Ref ref) =>
    CalendarSettingsRepository(ref.watch(appDatabaseProvider));
