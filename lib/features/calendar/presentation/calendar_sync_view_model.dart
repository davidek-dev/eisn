import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/calendar_gateway.dart';
import '../data/calendar_gateway_provider.dart';
import '../data/calendar_settings_store.dart';
import '../data/calendar_sync_service_provider.dart';
import '../domain/calendar_choice.dart';
import '../domain/calendar_models.dart';
import '../domain/calendar_settings.dart';
import 'calendar_sync_provider.dart';

part 'calendar_sync_view_model.g.dart';

/// Name of the calendar eisn. creates on request.
const String localCalendarName = 'eisn.';

/// What the calendar section shows. Immutable.
final class CalendarSyncState {
  const CalendarSyncState({
    required this.settings,
    required this.hasAccess,
    this.calendars = const [],
    this.accessDenied = false,
  });

  final CalendarSettings settings;

  /// Whether the calendar permission is granted.
  final bool hasAccess;

  /// The calendars on the phone. Empty without access.
  final List<CalendarInfo> calendars;

  /// True after a permission request that was not granted.
  final bool accessDenied;

  /// The writable calendars, the ones that can be chosen.
  List<CalendarInfo> get writableCalendars => [
    for (final c in calendars)
      if (c.isWritable) c,
  ];

  /// The chosen calendar, or null when none is chosen or it is gone.
  CalendarInfo? get chosen =>
      calendars.where((c) => c.id == settings.calendarId).firstOrNull;
}

/// ViewModel of the calendar section on the settings screen.
///
/// The permission is requested only in [setEnabled], when the user
/// switches the sync on. The sync itself runs in `calendarSyncProvider`,
/// which follows the stored settings.
@riverpod
class CalendarSyncViewModel extends _$CalendarSyncViewModel {
  @override
  Future<CalendarSyncState> build() async {
    final settings = await ref.watch(calendarSettingsStoreProvider.future);
    final gateway = ref.read(calendarGatewayProvider);
    return _load(gateway, settings);
  }

  Future<CalendarSyncState> _load(
    CalendarGateway gateway,
    CalendarSettings settings, {
    bool accessDenied = false,
  }) async {
    final hasAccess = await gateway.hasAccess();
    return CalendarSyncState(
      settings: settings,
      hasAccess: hasAccess,
      calendars: hasAccess ? await gateway.calendars() : const [],
      accessDenied: accessDenied,
    );
  }

  /// Switches the sync on or off.
  ///
  /// On: asks for the calendar permission if needed, picks the suggested
  /// calendar when none is chosen, then the sync starts. Off: stops the
  /// sync and removes the events eisn. created.
  Future<void> setEnabled(bool enabled) async {
    final store = ref.read(calendarSettingsStoreProvider.notifier);
    final gateway = ref.read(calendarGatewayProvider);
    final settings = await ref.read(calendarSettingsStoreProvider.future);

    if (!enabled) {
      await store.save(settings.copyWith(enabled: false));
      await ref.read(calendarSyncServiceProvider).removeAll();
      return;
    }

    if (!await gateway.hasAccess() && !await gateway.requestAccess()) {
      if (!ref.mounted) return;
      state = AsyncData(await _load(gateway, settings, accessDenied: true));
      return;
    }
    final calendars = await gateway.calendars();
    final current = calendars
        .where((c) => c.id == settings.calendarId && c.isWritable)
        .firstOrNull;
    final calendar = current ?? suggestCalendar(calendars);
    await store.save(
      settings.copyWith(enabled: true, calendarId: calendar?.id),
    );
  }

  /// Writes the events into the calendar [id] from now on.
  Future<void> chooseCalendar(String id) async {
    final settings = await ref.read(calendarSettingsStoreProvider.future);
    await ref
        .read(calendarSettingsStoreProvider.notifier)
        .save(settings.copyWith(calendarId: id));
  }

  /// Sets the start time of the sessions, in minutes after midnight.
  Future<void> setStartMinutes(int minutes) async {
    final settings = await ref.read(calendarSettingsStoreProvider.future);
    await ref
        .read(calendarSettingsStoreProvider.notifier)
        .save(settings.copyWith(startMinutes: minutes));
  }

  /// Creates the local calendar [localCalendarName] and chooses it.
  Future<void> createLocalCalendar() async {
    final id = await ref
        .read(calendarGatewayProvider)
        .createLocalCalendar(localCalendarName);
    await chooseCalendar(id);
  }

  /// Syncs again now, for example after the calendar was changed in
  /// another app.
  void syncNow() {
    ref.invalidate(nowProvider);
    ref.invalidate(calendarSyncProvider);
  }

  /// Opens the system settings of the app to allow the calendar there.
  Future<void> openAppSettings() =>
      ref.read(calendarGatewayProvider).openAppSettings();
}
