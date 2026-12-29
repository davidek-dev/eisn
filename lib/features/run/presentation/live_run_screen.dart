import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/platform/lock_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../goals/data/goals_provider.dart';
import '../../goals/presentation/goals_screen.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/presentation/run_names.dart';
import '../../plan/presentation/today_view_model.dart';
import '../data/geolocator_position_source.dart';
import '../data/run_providers.dart';
import '../domain/run_format.dart';
import 'how_was_it.dart';
import 'live_run_active.dart';
import 'live_run_ready.dart';
import 'live_run_view_model.dart';
import 'location_permission_flow.dart';
import 'run_detail_screen.dart';
import 'where_it_hurts.dart';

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
      return const Scaffold(body: Center(child: EisnDotLoader()));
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
      child: switch (state.stage) {
        LiveRunStage.ready => LiveRunReady(
          plan: state.session.plan,
          title: switch (today.value?.plan.runWalk) {
            final run? => l10n.runShortName(run),
            null => l10n.runLiveFreeRun,
          },
          onClose: () => Navigator.of(context).maybePop(),
          onPrepare: () => ensureLocationForRun(
            context,
            ref.read(locationAccessProvider),
          ),
          onStart: () => _start(context, ref),
          onCount: ref.read(liveRunViewModelProvider.notifier).count,
        ),
        LiveRunStage.active || LiveRunStage.saving => LiveRunActive(
          state: state,
          onPause: model.pause,
          onResume: model.resume,
          onFinish: () => _confirmFinish(context, model),
        ),
        LiveRunStage.finished => _AfterRun(state: state, model: model),
      },
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final notification = RunNotificationText(
      title: l10n.runNotificationTitle,
      body: l10n.runNotificationBody,
      channelName: l10n.runNotificationChannel,
      color: Theme.of(context).colorScheme.primary,
    );
    await ref.read(liveRunViewModelProvider.notifier).start(notification);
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

/// After the run: the result, then how it felt. When storing the run failed
/// it stays here until it worked; the recording is safe on the device.
class _AfterRun extends ConsumerStatefulWidget {
  const _AfterRun({required this.state, required this.model});

  final LiveRunState state;
  final LiveRunViewModel model;

  @override
  ConsumerState<_AfterRun> createState() => _AfterRunState();
}

class _AfterRunState extends ConsumerState<_AfterRun> {
  bool _asking = false;

  /// Goals this run reached, shown before leaving.
  List<NewGoal> _goals = const [];

  void _close() => Navigator.of(context).maybePop();

  /// Shows the new goals first, if there are any. Never blocks leaving: when
  /// they cannot be read, they come up after the next run.
  Future<void> _leave() async {
    var goals = const <NewGoal>[];
    // Listened to, so the provider stays alive until it has answered.
    ref.invalidate(goalsProvider);
    final answer = ref.listenManual(newGoalsProvider.future, (_, _) {});
    try {
      goals = await answer.read();
    } on Object {
      // Leave without them.
    } finally {
      answer.close();
    }
    if (!mounted) return;
    if (goals.isEmpty) {
      _close();
    } else {
      setState(() => _goals = goals);
    }
  }

  Future<void> _save(int feel, PainLevel pain, Hurt? hurt) async {
    final l10n = AppLocalizations.of(context);
    final run = widget.state.session;
    final end = run.finishedAt ?? widget.state.now;
    final saved = await ref
        .read(todayViewModelProvider.notifier)
        .saveRunLog(
          TrainingLog(
            outcome: LogOutcome.done,
            feel: feel,
            pain: pain,
            note: hurt == null
                ? null
                : l10n.painNote(
                    l10n.hurtPart(hurt.part.name),
                    hurt.left ? l10n.sideLeft : l10n.sideRight,
                    hurt.strength,
                  ),
            distanceMeters: run.distanceMeters.round(),
            durationMinutes: (run.movingTimeAt(end).inSeconds / 60).round(),
          ),
        );
    if (!mounted) return;
    if (saved) {
      await _leave();
    } else {
      showEisnToast(context, message: l10n.planLogSaveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final id = state.runId;
    if (id == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(nightGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                NightValue(
                  formatRunDistanceKm(state.session.distanceMeters),
                  l10n.runLiveUnitKm,
                  size: EisnType.result,
                  unitSize: EisnType.lead,
                ),
                const SizedBox(height: Space.l),
                Text(
                  l10n.runLiveSaveFailed,
                  style: EisnType.plain(EisnType.lead),
                ),
                const Spacer(),
                NightButton(
                  label: l10n.runLiveRetrySave,
                  onPressed: widget.model.retrySave,
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_goals.isNotEmpty) {
      return NewGoalsScreen(goals: _goals, onDone: _close);
    }
    if (_asking) return HowWasIt(onSave: _save, onSkip: _leave);
    return RunDetailScreen(
      id: id,
      onClose: _leave,
      onHowWasIt: () =>
          state.plannedRun ? setState(() => _asking = true) : _leave(),
    );
  }
}
