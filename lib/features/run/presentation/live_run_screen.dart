import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../core/platform/lock_screen.dart';
import '../../../core/widgets/live/live.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/presentation/today_view_model.dart';
import '../../plan/presentation/training_log_sheet.dart';
import '../data/geolocator_position_source.dart';
import '../data/run_providers.dart';
import '../domain/run_format.dart';
import '../domain/run_interval_plan.dart';
import 'live_run_view_model.dart';
import 'location_permission_flow.dart';

/// The screen the runner looks at during a run (EIS-102): start, pause,
/// resume and finish, the block with the time left, and distance, pace and
/// moving time as big numbers. After the run it shows the summary; the run
/// is already in the training log by then.
///
/// The run only starts with the app in the foreground. Afterwards the
/// foreground service keeps tracking with the screen locked.
class LiveRunScreen extends ConsumerWidget {
  const LiveRunScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The plan of today is read when the view model is built, so wait for
    // it. Watching it here also keeps the today view model alive during
    // the run, so the finished run can be logged.
    final today = ref.watch(todayViewModelProvider);
    if (!today.hasValue && !today.hasError) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: EisnGlassAppBar(title: l10n.runLiveTitle),
        body: const Center(child: EisnDotLoader()),
      );
    }
    // Only while a run is going: the lock screen covers the app again before
    // the summary, so nothing but the live numbers shows on a locked phone.
    ref.listen(liveRunViewModelProvider.select((s) => s.stage), (_, stage) {
      unawaited(
        ref.read(lockScreenProvider).showApp(on: stage == LiveRunStage.active),
      );
    });
    final state = ref.watch(liveRunViewModelProvider);
    final model = ref.read(liveRunViewModelProvider.notifier);
    final canLeave =
        state.stage == LiveRunStage.ready ||
        state.stage == LiveRunStage.finished;

    return PopScope(
      canPop: canLeave,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) showEisnToast(context, message: l10n.runLiveFinishFirst);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: EisnGlassAppBar(title: l10n.runLiveTitle),
        body: SafeArea(
          top: false,
          child: switch (state.stage) {
            LiveRunStage.ready => _Ready(
              state: state,
              onStart: () => _start(context, ref),
            ),
            LiveRunStage.active || LiveRunStage.saving => _Active(
              state: state,
              onPause: model.pause,
              onResume: model.resume,
              onFinish: () => _confirmFinish(context, model),
            ),
            LiveRunStage.finished => _Summary(
              state: state,
              onRetry: model.retrySave,
              onDone: () => Navigator.of(context).maybePop(),
            ),
          },
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final notification = RunNotificationText(
      title: l10n.runNotificationTitle,
      body: l10n.runNotificationBody,
      channelName: l10n.runNotificationChannel,
    );
    final model = ref.read(liveRunViewModelProvider.notifier);
    final granted = await ensureLocationForRun(
      context,
      ref.read(locationAccessProvider),
    );
    if (granted) await model.start(notification);
  }

  Future<void> _confirmFinish(
    BuildContext context,
    LiveRunViewModel model,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showEisnDialog(
      context: context,
      title: l10n.runLiveFinishConfirmTitle,
      body: l10n.runLiveFinishConfirmBody,
      confirmLabel: l10n.runLiveFinish,
      cancelLabel: l10n.runLiveKeepGoing,
    );
    if (ok == true) await model.finish();
  }
}

/// Padding around the content of every stage: below the glass app bar,
/// above the controls.
EdgeInsets _contentPadding(BuildContext context) => EdgeInsets.fromLTRB(
  Space.l,
  // Below an extended app bar the scaffold reports its height as padding.
  MediaQuery.paddingOf(context).top + Space.m,
  Space.l,
  Space.l,
);

/// Scrolling content with [controls] pinned at the bottom, so the buttons
/// stay in thumb reach and nothing is clipped at the largest font size.
class _Frame extends StatelessWidget {
  const _Frame({required this.children, required this.controls});

  final List<Widget> children;
  final Widget controls;

  @override
  Widget build(BuildContext context) {
    final padding = _contentPadding(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              padding.left,
              padding.top,
              padding.right,
              Space.m,
            ),
            children: children,
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            padding.left,
            Space.s,
            padding.right,
            padding.bottom,
          ),
          child: controls,
        ),
      ],
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({required this.state, required this.onStart});

  final LiveRunState state;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final plan = state.session.plan;
    return _Frame(
      controls: LiveControls(
        primaryLabel: l10n.runLiveStart,
        primaryIcon: EisnGlyphs.play,
        onPrimary: onStart,
      ),
      children: [
        if (plan.isEmpty)
          Text(l10n.runLiveFreeRun, style: text.titleMedium)
        else ...[
          LiveNumber(
            value: formatRunClock(plan.totalDuration),
            label: l10n.runLiveMovingTime,
            size: LiveNumberSize.hero,
          ),
          const SizedBox(height: Space.l),
          LiveBlockStrip(blocks: _blocks(plan, null)),
        ],
        const SizedBox(height: Space.xl),
        Text(l10n.runLiveReadyHint, style: text.bodyMedium),
      ],
    );
  }
}

class _Active extends StatelessWidget {
  const _Active({
    required this.state,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
  });

  final LiveRunState state;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = state.session;
    final now = state.now;
    final saving = state.stage == LiveRunStage.saving;
    final paused = state.isPaused;

    final distance = formatRunDistanceKm(session.distanceMeters);
    final pace = formatRunPace(session.currentPaceSecPerKm(now));
    final avg = formatRunPace(session.averagePaceSecPerKm(now));

    return _Frame(
      controls: LiveControls(
        primaryLabel: paused ? l10n.runLiveResume : l10n.runLivePause,
        primaryIcon: paused ? EisnGlyphs.play : EisnGlyphs.pause,
        onPrimary: saving ? null : (paused ? onResume : onPause),
        secondaryLabel: l10n.runLiveFinish,
        secondaryIcon: EisnGlyphs.stop,
        onSecondaryTap: saving ? null : onFinish,
      ),
      children: [
        if (state.locationLost) ...[
          EisnBanner(
            kind: EisnBannerKind.warning,
            message: l10n.runLiveGpsLost,
          ),
          const SizedBox(height: Space.m),
        ],
        if (paused) ...[
          EisnBanner(kind: EisnBannerKind.info, message: l10n.runLivePaused),
          const SizedBox(height: Space.m),
        ],
        if (!session.plan.isEmpty) ...[
          Center(child: _BlockHeader(state: state)),
          const SizedBox(height: Space.l),
          LiveBlockStrip(
            blocks: _blocks(session.plan, state.position?.segmentIndex),
          ),
          const SizedBox(height: Space.xl),
        ],
        LiveNumber(
          value: formatRunClock(session.movingTimeAt(now)),
          label: l10n.runLiveMovingTime,
          size: session.plan.isEmpty
              ? LiveNumberSize.hero
              : LiveNumberSize.large,
        ),
        const SizedBox(height: Space.l),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LiveNumber(
                value: distance,
                unit: l10n.runLiveUnitKm,
                label: l10n.runLiveDistance,
                semanticLabel:
                    '${l10n.runLiveDistance}, '
                    '${l10n.runLiveDistanceSpoken(distance)}',
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: LiveNumber(
                value: pace,
                unit: l10n.runLiveUnitPerKm,
                label: l10n.runLivePace,
                semanticLabel:
                    '${l10n.runLivePace}, ${l10n.runLivePaceSpoken(pace)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.l),
        LiveNumber(
          value: avg,
          unit: l10n.runLiveUnitPerKm,
          label: l10n.runLiveAvgPace,
          semanticLabel:
              '${l10n.runLiveAvgPace}, ${l10n.runLivePaceSpoken(avg)}',
        ),
      ],
    );
  }
}

/// The current block with its ring, or the end-of-plan message.
class _BlockHeader extends StatelessWidget {
  const _BlockHeader({required this.state});

  final LiveRunState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final position = state.position;
    if (position == null) {
      return LiveBlockHeader(
        title: l10n.runLivePlanDone,
        remaining: formatRunClock(Duration.zero),
        progress: 1,
        next: l10n.runLivePlanDoneHint,
      );
    }
    final total = position.segment.duration;
    final progress =
        1 - position.remaining.inMicroseconds / total.inMicroseconds;
    final next = state.nextSegment;
    return LiveBlockHeader(
      title: _phaseName(l10n, position.phase),
      remaining: formatRunRemaining(position.remaining),
      progress: progress,
      next: next == null
          ? null
          : l10n.runLiveNext(
              _phaseName(l10n, next.phase),
              formatRunClock(next.duration),
            ),
    );
  }
}

String _phaseName(AppLocalizations l10n, RunPhase phase) => switch (phase) {
  RunPhase.run => l10n.runLivePhaseRun,
  RunPhase.walk => l10n.runLivePhaseWalk,
};

/// The blocks of [plan] for the strip: blocks before [current] are done.
/// With a null [current] every block is upcoming.
List<LiveBlock> _blocks(IntervalPlan plan, int? current) => [
  for (var i = 0; i < plan.segments.length; i++)
    LiveBlock(
      weight: plan.segments[i].duration.inSeconds.toDouble(),
      state: switch (current) {
        null => LiveBlockState.upcoming,
        final c when i < c => LiveBlockState.done,
        final c when i == c => LiveBlockState.current,
        _ => LiveBlockState.upcoming,
      },
    ),
];

class _Summary extends ConsumerWidget {
  const _Summary({
    required this.state,
    required this.onRetry,
    required this.onDone,
  });

  final LiveRunState state;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = state.session;
    final end = session.finishedAt ?? state.now;
    final avg = formatRunPace(session.averagePaceSecPerKm(end));
    final distance = formatRunDistanceKm(session.distanceMeters);

    return _Frame(
      controls: LiveControls(
        primaryLabel: l10n.runLiveDone,
        onPrimary: state.saveFailed ? null : onDone,
      ),
      children: [
        if (state.saveFailed) ...[
          EisnBanner(
            kind: EisnBannerKind.error,
            message: l10n.runLiveSaveFailed,
          ),
          const SizedBox(height: Space.s),
          EisnButton(
            label: l10n.runLiveRetrySave,
            variant: EisnButtonVariant.outlined,
            onPressed: onRetry,
          ),
          const SizedBox(height: Space.m),
        ],
        LiveSummaryCard(
          title: l10n.runLiveSummaryTitle,
          subtitle: state.saveFailed ? null : l10n.runLiveSummarySubtitle,
          stats: [
            LiveStat(
              label: l10n.runLiveDistance,
              value: distance,
              unit: l10n.runLiveUnitKm,
              semanticLabel:
                  '${l10n.runLiveDistance}, '
                  '${l10n.runLiveDistanceSpoken(distance)}',
            ),
            LiveStat(
              label: l10n.runLiveDuration,
              value: formatRunClock(session.movingTimeAt(end)),
            ),
            LiveStat(
              label: l10n.runLiveAvgPace,
              value: avg,
              unit: l10n.runLiveUnitPerKm,
              semanticLabel:
                  '${l10n.runLiveAvgPace}, ${l10n.runLivePaceSpoken(avg)}',
            ),
          ],
          footer: state.plannedRun
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: EisnButton(
                    label: l10n.planLogOpen,
                    variant: EisnButtonVariant.text,
                    size: EisnButtonSize.small,
                    onPressed: () => _log(context, ref),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  /// Opens the log sheet and saves what the runner wrote, like the today
  /// view does.
  Future<void> _log(BuildContext context, WidgetRef ref) async {
    final failed = AppLocalizations.of(context).planLogSaveFailed;
    final log = await showTrainingLogSheet(
      context: context,
      initial: const TrainingLog(outcome: LogOutcome.done),
    );
    if (log == null || !context.mounted) return;
    final saved = await ref
        .read(todayViewModelProvider.notifier)
        .saveRunLog(log);
    if (!saved && context.mounted) showEisnToast(context, message: failed);
  }
}
