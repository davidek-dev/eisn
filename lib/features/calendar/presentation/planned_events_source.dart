import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../l10n/app_localizations_en.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/data/training_log_repository.dart';
import '../../plan/data/training_session_repository.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/run_walk_plan.dart';
import '../domain/planned_event.dart';
import '../domain/planned_events.dart';

/// The events the plan wants in the calendar for the [syncWindowDays] days
/// from [from], read through the public plan API: the plan engine, the
/// stored sessions and the skipped runs.
///
/// Titles are English, like the rest of the app, and read from the same
/// strings as the screens.
Future<List<PlannedEvent>> loadPlannedEvents(
  Ref ref, {
  required PlanDate from,
  required int startMinutes,
}) async {
  final settings = ref.read(planSettingsProvider);
  final skipped = await ref.read(skippedRunDatesProvider.future);
  final sessions = await ref
      .read(trainingSessionRepositoryProvider)
      .sessionsBetween(
        from.toLocalDateTime(),
        from.addDays(syncWindowDays).toLocalDateTime(),
      );
  final l10n = AppLocalizationsEn();
  return plannedEventsFor(
    from: from,
    days: [
      for (var i = 0; i < syncWindowDays; i++)
        dayPlanFor(from.addDays(i), settings, skipped: skipped),
    ],
    sessions: sessions,
    skippedRuns: skipped,
    startMinutes: startMinutes,
    runTitle: (run) => l10n.calendarEventRun(switch (run.kind) {
      RunWalkKind.main => l10n.planRunMain,
      RunWalkKind.easy => l10n.planRunEasy,
    }),
  );
}
