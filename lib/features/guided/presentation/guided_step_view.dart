import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/live/live.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/guided_session.dart';
import '../domain/guided_step.dart';
import 'guided_glyphs.dart';
import 'guided_labels.dart';
import 'guided_view_model.dart';

/// The running step: what to do, the countdown or the reps, what comes
/// next, and the controls. Asks before the session is ended.
///
/// [figure] is the slot for the exercise demo (a later issue). It sits
/// between the title and the timer and takes no room while it is null.
class GuidedStepView extends StatelessWidget {
  const GuidedStepView({
    required this.state,
    required this.model,
    required this.onEnd,
    this.figure,
    super.key,
  });

  final GuidedState state;
  final GuidedViewModel model;
  final VoidCallback onEnd;
  final Widget? figure;

  Future<void> _confirmEnd(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final wasRunning = state.session.isRunning;
    if (wasRunning) model.pause();
    final end = await showEisnDialog(
      context: context,
      title: l10n.guidedLeaveTitle,
      body: l10n.guidedLeaveBody,
      confirmLabel: l10n.guidedLeaveConfirm,
      cancelLabel: l10n.guidedLeaveCancel,
    );
    if (end ?? false) {
      onEnd();
    } else if (wasRunning) {
      model.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final session = state.session;
    final step = session.current;
    final following = session.next;
    final afterThat = session.index + 2 < session.steps.length
        ? session.steps[session.index + 2]
        : null;
    final paused = !session.isRunning;
    // A rest is named by its ring; the headline would repeat it.
    final showHeadline = paused || step.kind != GuidedStepKind.rest;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmEnd(context);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EisnIconButton(
                  icon: EisnGlyphs.close,
                  label: l10n.guidedClose,
                  onPressed: () => _confirmEnd(context),
                ),
                Expanded(
                  child: Text(
                    l10n.guidedStepCounter(
                      session.workStepNumber,
                      session.workStepCount,
                    ),
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox.square(dimension: Sizes.tapTarget),
              ],
            ),
            EisnLinearProgress(
              value: (session.workStepNumber - 1) / session.workStepCount,
              semanticLabel: l10n.guidedStepCounter(
                session.workStepNumber,
                session.workStepCount,
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: Space.l),
                        Semantics(
                          liveRegion: true,
                          child: Column(
                            children: [
                              // A timed step names its kind in the ring.
                              if (paused || !step.isTimed)
                                Text(
                                  paused
                                      ? l10n.guidedPaused
                                      : l10n.guidedKind(step.kind),
                                  style: text.labelLarge,
                                ),
                              const SizedBox(height: Space.xs),
                              if (showHeadline)
                                Text(
                                  l10n.guidedStepTitle(
                                    step,
                                    following: following,
                                  ),
                                  style: text.headlineMedium,
                                  textAlign: TextAlign.center,
                                ),
                              if (l10n.guidedStepDetail(step) case final detail?
                                  when detail.isNotEmpty)
                                Text(
                                  detail,
                                  style: text.bodyLarge,
                                  textAlign: TextAlign.center,
                                ),
                            ],
                          ),
                        ),
                        if (figure case final figure?) ...[
                          const SizedBox(height: Space.m),
                          figure,
                        ],
                        const SizedBox(height: Space.l),
                        _Hero(
                          state: state,
                          step: step,
                          next: l10n.guidedNextText(following, afterThat),
                        ),
                        if (step.isTimed == false) ...[
                          const SizedBox(height: Space.l),
                          Text(
                            l10n.guidedNextText(following, afterThat),
                            style: text.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: Space.m),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _Controls(session: session, model: model),
            const SizedBox(height: Space.l),
          ],
        ),
      ),
    );
  }
}

/// The countdown ring of a timed step, or the reps of a counted set.
class _Hero extends StatelessWidget {
  const _Hero({required this.state, required this.step, required this.next});

  final GuidedState state;
  final GuidedStep step;
  final String next;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = state.session;
    final secondsLeft = state.secondsLeft;

    if (secondsLeft == null) {
      return LiveNumber(
        value: '${step.reps}',
        label: l10n.guidedRepsText(step),
        size: LiveNumberSize.hero,
        alignment: CrossAxisAlignment.center,
      );
    }
    return LiveBlockHeader(
      title: l10n.guidedKind(step.kind),
      remaining: _clock(secondsLeft),
      progress: session.progress(state.now),
      next: next,
      semanticLabel: l10n.guidedSecondsLeft(secondsLeft),
    );
  }

  /// `0:30`, or `1:05`.
  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// The main action (done for a counted set, pause or resume for a timed
/// step) with back and skip one tap below.
class _Controls extends StatelessWidget {
  const _Controls({required this.session, required this.model});

  final GuidedSession session;
  final GuidedViewModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final counted = !session.current.isTimed;
    final running = session.isRunning;
    final pauseLabel = running ? l10n.guidedPause : l10n.guidedResume;
    final pauseIcon = running ? EisnGlyphs.pause : EisnGlyphs.play;
    final pause = running ? model.pause : model.resume;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiveControls(
          primaryLabel: counted ? l10n.guidedDone : pauseLabel,
          primaryIcon: counted ? null : pauseIcon,
          onPrimary: counted ? (running ? model.done : null) : pause,
        ),
        const SizedBox(height: Space.s),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            EisnIconButton(
              icon: GuidedGlyphs.skipBack,
              label: l10n.guidedBack,
              onPressed: model.back,
            ),
            // A counted set has no clock to stop, but the session can
            // still be paused.
            if (counted)
              EisnIconButton(
                icon: pauseIcon,
                label: pauseLabel,
                onPressed: pause,
              ),
            EisnIconButton(
              icon: GuidedGlyphs.skipNext,
              label: l10n.guidedSkip,
              onPressed: running ? model.skip : null,
            ),
          ],
        ),
      ],
    );
  }
}
