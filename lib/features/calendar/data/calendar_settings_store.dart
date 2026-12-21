import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/calendar_settings.dart';
import 'calendar_settings_repository.dart';

part 'calendar_settings_store.g.dart';

/// The calendar sync settings. Kept alive: the sync and the settings
/// section both follow it.
@Riverpod(keepAlive: true)
class CalendarSettingsStore extends _$CalendarSettingsStore {
  @override
  Future<CalendarSettings> build() =>
      ref.read(calendarSettingsRepositoryProvider).load();

  /// Makes [settings] current and stores them. If storing fails the
  /// previous settings come back and the error is rethrown.
  Future<void> save(CalendarSettings settings) async {
    final previous = state;
    state = AsyncData(settings);
    try {
      await ref.read(calendarSettingsRepositoryProvider).save(settings);
    } on Object {
      state = previous;
      rethrow;
    }
  }
}
