import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/theme.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/live/live.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/catalog_labels.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/presentation/exercise_labels.dart';
import '../../plan/presentation/training_log_sheet.dart';
import '../../run/domain/run_format.dart';
import '../domain/guided_plan.dart';
import '../domain/guided_session.dart';
import '../domain/guided_source.dart';
import 'guided_view_model.dart';

/// Leads through a training step by step (EIS-21): one exercise at a time
/// with the time left, what comes next and how to do it. Moves on by
/// itself; pause, back and skip stay in thumb reach.
class GuidedScreen extends ConsumerStatefulWidget {
  const GuidedScreen({required this.source, super.key});

  final GuidedSource source;

  @override
  ConsumerState<GuidedScreen> createState() => _GuidedScreenState();
}

class _GuidedScreenState extends ConsumerState<GuidedScreen> {
  late final AppLifecycleListener _lifecycle;

  GuidedViewModel get _model =>
      ref.read(guidedViewModelProvider(widget.source).notifier);

  @override
  void initState() {
    super.initState();
    // Nothing runs while the app is in the background, so the training
    // waits where it was instead of racing ahead.
    _lifecycle = AppLifecycleListener(onHide: () => _model.pause());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final guided = ref.watch(guidedViewModelProvider(widget.source));
    final state = guided.value;
    final title = _title(l10n, state);

    if (state == null) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: EisnGlassAppBar(title: title),
        body: guided.hasError
            ? Center(
                child: EisnEmptyState(
                  icon: EisnGlyphs.error,
                  title: l10n.guidedLoadError,
                ),
              )
            : const Center(child: EisnDotLoader()),
      );
    }

    final canLeave = !state.started || state.session.isFinished;
    // A full colour means recording, a pause goes back to black.
    final recording = state.started && state.session.isRunning;
    final shades = Shades.of(context);
    return PopScope(
      canPop: canLeave,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmFinish(context);
      },
      child: AnimatedTheme(
        duration: Motion.of(context, Motion.base),
        data: recording
            ? EisnTheme.recording(
                Theme.of(context),
                shades.calm,
                shades.on(shades.calm),
              )
            : Theme.of(context),
        child: Scaffold(
        extendBodyBehindAppBar: !recording,
        appBar: recording ? null : EisnGlassAppBar(title: title),
        body: SafeArea(
          top: recording,
          child: !state.started
              ? _Overview(state: state, onStart: _model.start)
              : state.session.isFinished
              ? _Summary(
                  source: widget.source,
                  state: state,
                  onRetry: _model.retrySave,
                  onLog: () => _log(context),
                  onDone: () => Navigator.of(context).maybePop(),
                )
              : _Active(state: state, model: _model),
        ),
        ),
      ),
    );
  }

  String _title(AppLocalizations l10n, GuidedState? state) =>
      switch (widget.source.kind) {
        GuidedKind.routine => l10n.planSectionMorningRoutine,
        GuidedKind.strength => l10n.guidedTitleStrength,
        GuidedKind.followUp => l10n.guidedTitleFollowUp,
        GuidedKind.exercise =>
          state?.catalog.byId(widget.source.exerciseId!)?.name ??
              l10n.strengthDetailTitle,
      };

  Future<void> _confirmFinish(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    _model.pause();
    final ok = await showEisnDialog(
      context: context,
      title: l10n.guidedFinishConfirmTitle,
      body: l10n.guidedFinishConfirmBody,
      confirmLabel: l10n.runLiveFinish,
      cancelLabel: l10n.runLiveKeepGoing,
    );
    if (ok == true) {
      _model.finish();
    } else {
      _model.resume();
    }
  }

  Future<void> _log(BuildContext context) async {
    final failed = AppLocalizations.of(context).planLogSaveFailed;
    final log = await showTrainingLogSheet(
      context: context,
      initial: const TrainingLog(outcome: LogOutcome.done),
    );
    if (log == null) return;
    final saved = await _model.saveLog(log);
    if (!saved && context.mounted) showEisnToast(context, message: failed);
  }
}

/// Texts of a guided exercise: the plan's own name and dose, or the ones of
/// the library.
extension on AppLocalizations {
  String guidedName(GuidedState state, GuidedExercise exercise) =>
      switch (exercise.dose) {
        final dose? => exerciseTitle(dose),
        null => state.catalog.byId(exercise.catalogId)?.name ?? '',
      };

  /// Sets and repetitions or hold, as everywhere else in the app.
  String guidedDose(GuidedState state, GuidedExercise exercise) =>
      switch (exercise.dose) {
        final dose? => doseText(dose),
        null => switch (state.catalog.byId(exercise.catalogId)?.dosage) {
          final dosage? => dosageText(dosage),
          null => '',
        },
      };

  /// What one set asks for, for example `12 reps, hold 2 s`.
  String guidedSetText(GuidedExercise exercise) {
    final reps = exercise.reps;
    final hold = exercise.holdSeconds;
    if (reps == null) return guidedHold(hold!);
    final text = exercise.perSide && !exercise.splitsSides
        ? guidedRepsEachSide(reps)
        : guidedReps(reps);
    return hold == null ? text : guidedRepsWithHold(text, hold);
  }

  String guidedSideName(GuidedSide side) => switch (side) {
    GuidedSide.left => guidedSideLeft,
    GuidedSide.right => guidedSideRight,
  };
}

/// Scrolling content with [controls] pinned at the bottom, so the buttons
/// stay in thumb reach and nothing is clipped at the largest font size.
class _Frame extends StatelessWidget {
  const _Frame({required this.children, required this.controls});

  final List<Widget> children;
  final Widget controls;

  @override
  Widget build(BuildContext context) {
    // Below an extended app bar the scaffold reports its height as padding.
    final top = MediaQuery.paddingOf(context).top;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              Space.l,
              top + Space.m,
              Space.l,
              Space.m,
            ),
            children: children,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.l,
            Space.s,
            Space.l,
            Space.l,
          ),
          child: controls,
        ),
      ],
    );
  }
}

/// Before the start: how long it takes and what comes.
class _Overview extends StatelessWidget {
  const _Overview({required this.state, required this.onStart});

  final GuidedState state;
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
        LiveNumber(
          value: '${(plan.total.inSeconds / 60).ceil()}',
          unit: l10n.guidedMinutesUnit,
          label: l10n.guidedDurationLabel,
          size: LiveNumberSize.hero,
        ),
        const SizedBox(height: Space.l),
        EisnCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, exercise) in plan.exercises.indexed) ...[
                if (i > 0) const SizedBox(height: Space.m),
                Text(
                  l10n.guidedName(state, exercise),
                  style: text.bodyLarge,
                ),
                Text(l10n.guidedDose(state, exercise), style: text.labelSmall),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        Text(l10n.guidedHint, style: text.bodyMedium),
      ],
    );
  }
}

/// During the training: one step, big enough to read from the floor.
class _Active extends StatelessWidget {
  const _Active({required this.state, required this.model});

  final GuidedState state;
  final GuidedViewModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final session = state.session;
    final step = session.step;
    final exercise = session.exercise;
    final side = step.side;
    final cues = state.catalog.byId(exercise.catalogId)?.cues ?? const [];
    final completed = session.completedExercises;

    return _Frame(
      controls: _Controls(session: session, model: model),
      children: [
        LiveBlockStrip(
          semanticLabel: l10n.guidedProgress(
            step.exercise + 1,
            session.plan.exercises.length,
          ),
          blocks: [
            for (var i = 0; i < session.plan.exercises.length; i++)
              LiveBlock(
                weight: 1,
                state: i == step.exercise
                    ? LiveBlockState.current
                    : completed.contains(i)
                    ? LiveBlockState.done
                    : LiveBlockState.upcoming,
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        // Announced on every new step, not on every second.
        Semantics(
          liveRegion: true,
          container: true,
          child: Column(
            children: [
              Text(
                l10n.guidedName(state, exercise),
                textAlign: TextAlign.center,
                style: text.headlineMedium,
              ),
              const SizedBox(height: Space.xs),
              Text(
                [
                  if (exercise.sets > 1)
                    l10n.guidedSetOf(step.set, exercise.sets),
                  l10n.guidedSetText(exercise),
                  if (side != null) l10n.guidedSideName(side),
                ].join(' / '),
                textAlign: TextAlign.center,
                style: text.bodyLarge,
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        Center(
          child: LiveBlockHeader(
            title: !session.isRunning
                ? l10n.runLivePaused
                : switch (step.kind) {
                    GuidedStepKind.ready => l10n.guidedStepReady,
                    GuidedStepKind.rest => l10n.guidedStepRest,
                    GuidedStepKind.switchSides => l10n.guidedStepSwitch,
                    GuidedStepKind.work =>
                      exercise.reps == null
                          ? l10n.guidedStepHold
                          : l10n.guidedStepReps,
                  },
            remaining: formatRunRemaining(session.remaining),
            progress: session.progress,
            next: _next(l10n),
          ),
        ),
        if (cues.isNotEmpty) ...[
          const SizedBox(height: Space.l),
          for (final cue in cues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xxs),
              child: Text(cue, style: text.bodyLarge),
            ),
        ],
      ],
    );
  }

  /// What follows the current step. A pause already shows its exercise, so
  /// only work steps announce something.
  String? _next(AppLocalizations l10n) {
    final session = state.session;
    if (!session.step.isWork) return null;
    final next = session.nextStep;
    if (next == null) return l10n.guidedNextNothing;
    if (next.kind == GuidedStepKind.switchSides) {
      return l10n.guidedNext(l10n.guidedStepSwitch);
    }
    if (next.exercise == session.step.exercise) {
      return l10n.guidedNext(
        l10n.guidedSetOf(next.set, session.exercise.sets),
      );
    }
    return l10n.guidedNext(
      l10n.guidedName(state, session.plan.exercises[next.exercise]),
    );
  }
}

/// Back, pause or resume, and skip.
class _Controls extends StatelessWidget {
  const _Controls({required this.session, required this.model});

  final GuidedSession session;
  final GuidedViewModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        EisnIconButton(
          icon: EisnGlyphs.stepBack,
          label: l10n.guidedBack,
          onPressed: model.back,
        ),
        const SizedBox(width: Space.m),
        Expanded(
          child: EisnButton(
            label: session.isRunning ? l10n.runLivePause : l10n.runLiveResume,
            icon: session.isRunning ? EisnGlyphs.pause : EisnGlyphs.play,
            size: EisnButtonSize.large,
            onPressed: session.isRunning ? model.pause : model.resume,
          ),
        ),
        const SizedBox(width: Space.m),
        EisnIconButton(
          icon: EisnGlyphs.stepForward,
          label: l10n.guidedSkip,
          onPressed: model.next,
        ),
      ],
    );
  }
}

/// After the training: what was done and where it went.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.source,
    required this.state,
    required this.onRetry,
    required this.onLog,
    required this.onDone,
  });

  final GuidedSource source;
  final GuidedState state;
  final VoidCallback onRetry;
  final VoidCallback onLog;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = state.session;
    final done = session.completedExercises.length;
    final total = session.plan.exercises.length;
    return _Frame(
      controls: LiveControls(
        primaryLabel: l10n.runLiveDone,
        onPrimary: state.saving ? null : onDone,
        secondaryLabel: state.sessionId == null ? null : l10n.guidedLog,
        onSecondaryTap: onLog,
      ),
      children: [
        LiveSummaryCard(
          title: done == total ? l10n.guidedDoneTitle : l10n.guidedEndedTitle,
          subtitle: done == 0
              ? null
              : state.ticksPlan
              ? l10n.guidedDoneTicked
              : state.sessionId != null
              ? l10n.guidedDoneSaved
              : null,
          stats: [
            LiveStat(
              label: l10n.runLiveDuration,
              value: formatRunClock(session.active),
            ),
            LiveStat(
              label: l10n.guidedExercisesLabel,
              value: '$done',
              unit: l10n.guidedOf(total),
            ),
          ],
        ),
        if (state.saveFailed) ...[
          const SizedBox(height: Space.m),
          EisnBanner(
            kind: EisnBannerKind.error,
            message: l10n.guidedSaveFailed,
          ),
          const SizedBox(height: Space.s),
          EisnButton(
            label: l10n.runLiveRetrySave,
            variant: EisnButtonVariant.outlined,
            onPressed: onRetry,
          ),
        ],
      ],
    );
  }
}
