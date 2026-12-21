import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'calendar_event_repository.dart';
import 'calendar_gateway_provider.dart';
import 'calendar_sync_service.dart';

part 'calendar_sync_service_provider.g.dart';

/// The one sync service of the app. Kept alive so syncs queue up behind
/// each other instead of running side by side.
@Riverpod(keepAlive: true)
CalendarSyncService calendarSyncService(Ref ref) => CalendarSyncService(
  gateway: ref.watch(calendarGatewayProvider),
  events: ref.watch(calendarEventRepositoryProvider),
);
