import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/data/plan_setup_store.dart';
import '../../plan/data/training_log_repository.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/presentation/today_view_model.dart';
import '../data/calendar_settings_store.dart';
import '../data/calendar_sync_service.dart';
import '../data/calendar_sync_service_provider.dart';
import '../domain/planned_events.dart';
import 'planned_events_source.dart';

part 'calendar_sync_provider.g.dart';

/// Syncs the planned sessions of the next 7 days into the chosen calendar
/// and says what it did. Null while the sync is off.
///
/// Runs when first read (the app does so at startup, not blocking the
/// first frame) and again whenever its inputs change: the sync settings,
/// the plan or its run days, skipped runs, and the today view (a session
/// done, a new day). Never throws: a failure is part of the result.
@Riverpod(keepAlive: true)
Future<SyncResult?> calendarSync(Ref ref) async {
  final settings = await ref.watch(calendarSettingsStoreProvider.future);
  if (!settings.isActive) return null;

  await ref.watch(planSetupStoreProvider.future);
  ref.watch(planSettingsProvider);
  ref.watch(skippedRunDatesProvider);
  ref.watch(todayViewModelProvider);
  final now = ref.watch(nowProvider);

  try {
    final from = PlanDate.fromLocal(now);
    final desired = await loadPlannedEvents(
      ref,
      from: from,
      startMinutes: settings.startMinutes,
    );
    return await ref
        .read(calendarSyncServiceProvider)
        .sync(
          calendarId: settings.calendarId!,
          desired: desired,
          from: from.toLocalDateTime(),
          to: from.addDays(syncWindowDays).toLocalDateTime(),
        );
  } on Object {
    return const SyncResult(failed: 1);
  }
}
