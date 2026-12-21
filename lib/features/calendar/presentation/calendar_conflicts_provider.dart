import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/domain/plan_date.dart';
import '../data/calendar_gateway_provider.dart';
import '../data/calendar_settings_store.dart';
import '../domain/conflicts.dart';
import '../domain/planned_events.dart';
import 'planned_events_source.dart';

part 'calendar_conflicts_provider.g.dart';

/// Overlaps between the planned sessions of the week starting on [monday]
/// and the user's other calendar events, by day. Read only: nothing in
/// the calendar is changed.
///
/// Empty while the sync is off or the calendar is not readable, and for
/// sessions that already ended. Never throws.
@riverpod
Future<Map<PlanDate, List<CalendarConflict>>> weekConflicts(
  Ref ref,
  PlanDate monday,
) async {
  final settings = await ref.watch(calendarSettingsStoreProvider.future);
  if (!settings.isActive) return const {};
  ref.watch(planSettingsProvider);
  final now = ref.watch(nowProvider);

  try {
    final gateway = ref.read(calendarGatewayProvider);
    if (!await gateway.hasAccess()) return const {};
    final planned = await loadPlannedEvents(
      ref,
      from: monday,
      startMinutes: settings.startMinutes,
    );
    final upcoming = [
      for (final p in planned)
        if (p.end.isAfter(now)) p,
    ];
    if (upcoming.isEmpty) return const {};
    final busy = await gateway.events(
      from: monday.toLocalDateTime(),
      to: monday.addDays(syncWindowDays).toLocalDateTime(),
    );
    final conflicts = findConflicts(upcoming, [for (final e in busy) e.event]);
    final byDay = <PlanDate, List<CalendarConflict>>{};
    for (final c in conflicts) {
      byDay.putIfAbsent(PlanDate.fromLocal(c.planned.start), () => []).add(c);
    }
    return byDay;
  } on Object {
    return const {};
  }
}
