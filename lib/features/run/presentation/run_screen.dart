import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/run_walk_plan.dart';
import '../../plan/presentation/today_view_model.dart';
import '../data/run_providers.dart';
import '../data/run_repository.dart';
import '../domain/run_format.dart';
import 'run_routes.dart';

/// The run section: start today's planned run (or a free run on a day
/// without one) and look back at finished runs.
///
/// Scrolls, and pads its end by the height of the floating navigation bar
/// (reported by the scaffold as bottom padding).
class RunScreen extends ConsumerWidget {
  const RunScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final planned = ref.watch(todayViewModelProvider).value?.plan.runWalk;
    final history = ref.watch(runHistoryProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        Space.l,
        Space.l,
        Space.l + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Semantics(
          header: true,
          child: Text(l10n.sectionRun, style: text.headlineMedium),
        ),
        const SizedBox(height: Space.m),
        _StartCard(run: planned),
        const SizedBox(height: Space.l),
        EisnSectionHeader(title: l10n.runHistoryTitle),
        switch (history) {
          AsyncValue(:final value?) when value.isEmpty => Text(
            l10n.runHistoryEmpty,
            style: text.bodyMedium,
          ),
          AsyncValue(:final value?) => Column(
            children: [for (final run in value) _HistoryRow(run: run)],
          ),
          AsyncError() => Text(l10n.runHistoryError, style: text.bodyMedium),
          _ => const EisnSkeleton(height: Space.xxl),
        },
      ],
    );
  }
}

/// What the next run is, and the button that opens the live run screen.
class _StartCard extends StatelessWidget {
  const _StartCard({required this.run});

  /// Today's planned run, null for a free run.
  final RunWalkSession? run;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return EisnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (run case final run?) ...[
            Text(switch (run.kind) {
              RunWalkKind.main => l10n.planRunMain,
              RunWalkKind.easy => l10n.planRunEasy,
            }, style: text.titleLarge),
            const SizedBox(height: Space.xs),
            Text(_intervals(l10n, run), style: text.titleMedium),
            const SizedBox(height: Space.xs),
            Text(
              l10n.planRunSubtitle(run.totalMinutes),
              style: text.bodyMedium,
            ),
          ] else
            Text(l10n.runLiveFreeRun, style: text.titleMedium),
          const SizedBox(height: Space.l),
          EisnButton(
            label: l10n.runLiveOpen,
            icon: EisnGlyphs.play,
            onPressed: () => context.push(runPath),
          ),
        ],
      ),
    );
  }

  /// A run without walk breaks reads as minutes, like on the today view.
  String _intervals(AppLocalizations l10n, RunWalkSession run) {
    final interval = run.interval;
    return interval.walkSeconds == 0
        ? l10n.planRunContinuous(
            (interval.repeats * interval.runSeconds / 60).round(),
          )
        : l10n.planRunIntervals(
            interval.repeats,
            interval.runSeconds,
            interval.walkSeconds,
          );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.run});

  final RunSummary run;

  @override
  Widget build(BuildContext context) {
    final km = run.distanceMeters / 1000;
    // No pace before 10 m, like the run session itself.
    final pace = run.distanceMeters < 10
        ? null
        : run.movingTime.inSeconds / km;
    return EisnListTile(
      title: DateFormat.MMMMEEEEd()
          .format(run.startedAt.toLocal())
          .toLowerCase(),
      subtitle: AppLocalizations.of(context).runHistoryRow(
        formatRunDistanceKm(run.distanceMeters),
        formatRunClock(run.movingTime),
        formatRunPace(pace),
      ),
    );
  }
}
