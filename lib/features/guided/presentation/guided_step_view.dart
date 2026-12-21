import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/icons.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/guided_session.dart';
import '../domain/guided_step.dart';
import 'guided_glyphs.dart';
import 'guided_labels.dart';
import 'guided_timer_ring.dart';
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
                              // A rest names itself in the headline.
                              if (paused || step.kind != GuidedStepKind.rest)
                                Text(
                                  paused
                                      ? l10n.guidedPaused
                                      : l10n.guidedKind(step.kind),
                                  style: text.labelLarge,
                                ),
                              const SizedBox(height: Space.xs),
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
                        _Hero(state: state, step: step),
                        const SizedBox(height: Space.l),
                        Text(
                          l10n.guidedNextText(following, afterThat),
                          style: text.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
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
  const _Hero({required this.state, required this.step});

  final GuidedState state;
  final GuidedStep step;

  /// Largest ring, so it never fills a tablet.
  static const double _maxRing = Space.xxxl * 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final numbers = NumberTheme.of(context);
    final session = state.session;
    final secondsLeft = state.secondsLeft;

    if (secondsLeft == null) {
      return Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${step.reps}', style: numbers.display),
          ),
          Text(
            l10n.guidedRepsText(step),
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final size = MediaQuery.sizeOf(context).width.clamp(0, _maxRing * 1.0);
    return GuidedTimerRing(
      progress: session.progress(state.now),
      remaining: session.remaining(state.now) ?? Duration.zero,
      running: session.isRunning,
      restartKey: (session.index, session.stepStart, session.isRunning),
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      // Graphics only: work in the accent, rests in the secondary colour.
      color: step.isWork ? scheme.primary : scheme.secondary,
      size: size.toDouble() * 0.75,
      semanticLabel: l10n.guidedSecondsLeft(secondsLeft),
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$secondsLeft', style: numbers.display),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.session, required this.model});

  final GuidedSession session;
  final GuidedViewModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final counted = !session.current.isTimed;
    final running = session.isRunning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (counted)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: EisnButton(
              label: l10n.guidedDone,
              size: EisnButtonSize.large,
              onPressed: running ? model.done : null,
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            EisnIconButton(
              icon: GuidedGlyphs.skipBack,
              label: l10n.guidedBack,
              onPressed: model.back,
            ),
            _RoundButton(
              icon: running ? GuidedGlyphs.pause : GuidedGlyphs.play,
              label: running ? l10n.guidedPause : l10n.guidedResume,
              filled: !counted,
              color: scheme.onSurface,
              onPressed: running ? model.pause : model.resume,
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

/// The big pause and play button: a ring around the glyph, accent filled
/// when it is the main action.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.color,
    required this.onPressed,
  });

  final EisnIconData icon;
  final String label;
  final bool filled;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: filled ? scheme.primary : Colors.transparent,
        shape: CircleBorder(
          side: filled
              ? BorderSide.none
              : BorderSide(
                  color: scheme.outlineVariant,
                  width: Sizes.controlStroke,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: Space.xxl + Space.s,
            child: Center(
              child: EisnIcon(
                icon,
                color: filled ? scheme.onPrimary : color,
                size: Sizes.icon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
