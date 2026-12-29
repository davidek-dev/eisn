import 'package:material_ui/material_ui.dart';

import '../../../core/design/dots.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/presentation/training_ring.dart';
import '../domain/run_format.dart';
import '../domain/run_interval_plan.dart';
import 'live_run_view_model.dart';

/// The ring of an interval plan at the moving time [second]. The first and
/// last walk are drawn as easy. A [second] below zero shows the plan before
/// the start, with everything but the running in [quiet].
List<Dot> planRing(
  IntervalPlan plan,
  double second, {
  required Color done,
  required Color next,
  required Color here,
  Color? quiet,
}) {
  final parts = <RingPart>[
    for (final (i, s) in plan.segments.indexed)
      (
        kind: s.phase == RunPhase.run
            ? RingKind.run
            : i == 0 || i == plan.segments.length - 1
            ? RingKind.easy
            : RingKind.walk,
        seconds: s.duration.inSeconds,
      ),
  ];
  return second < 0
      ? ringDots(parts, (run: next, soft: quiet ?? next, stretch: next))
      : liveRingDots(parts, second, done: done, next: next, here: here);
}

/// The screen while a run is recorded. A full colour means recording:
/// running and walking breaks have their own ground, a pause is black. Tap
/// the ring for big numbers.
class LiveRunActive extends StatefulWidget {
  const LiveRunActive({
    super.key,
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
  State<LiveRunActive> createState() => _LiveRunActiveState();
}

class _LiveRunActiveState extends State<LiveRunActive> {
  bool _big = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final state = widget.state;
    final session = state.session;
    final plan = session.plan;
    final position = state.position;
    final paused = state.isPaused;
    final saving = state.stage == LiveRunStage.saving;
    final walking = position?.phase == RunPhase.walk;

    final ground = paused
        ? ink.ground
        : walking
        ? ink.walkGround
        : ink.accent;
    final text = paused || walking ? EisnNight.text : ink.ground;
    final done = paused || walking ? ink.accent : ink.ground;
    final next = paused
        ? EisnNight.faint
        : walking
        ? ink.accentLow
        : ink.onAccentNext;

    final head = paused
        ? l10n.runLivePaused
        : position == null
        ? plan.isEmpty
              ? l10n.runLivePhaseRun
              : l10n.runLivePlanDone
        : walking
        ? l10n.runLivePhaseWalk
        : l10n.runLivePhaseRun;
    final moving = session.movingTimeAt(state.now);
    final time = position == null
        ? formatRunClock(moving)
        : formatRunRemaining(position.remaining);

    final runs = [
      for (final (i, s) in plan.segments.indexed)
        if (s.phase == RunPhase.run) i,
    ];
    final round = position == null
        ? null
        : runs.where((i) => i <= position.segmentIndex).length;
    final distance = formatRunDistanceKm(session.distanceMeters);
    final pace = formatRunPace(session.currentPaceSecPerKm(state.now));

    TextStyle label() =>
        EisnType.plain(19, color: text, weight: FontWeight.w400);

    return Scaffold(
      backgroundColor: ground,
      body: AnimatedContainer(
        duration: Motion.of(context, Motion.base),
        color: ground,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(nightGutter, Space.m, nightGutter, Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          liveRegion: true,
                          header: true,
                          child: Text(
                            head,
                            style: EisnType.thin(
                              EisnType.recordHead,
                              color: text,
                            ).copyWith(fontWeight: FontWeight.w300),
                          ),
                        ),
                      ),
                    ),
                    if (round != null && round > 0)
                      Text(
                        l10n.runRound(round, runs.length),
                        style: EisnType.plain(
                          22,
                          color: text,
                          weight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
                if (state.locationLost)
                  Text(l10n.runLiveGpsLost, style: label())
                else if (state.nextSegment case final segment?)
                  Text(
                    l10n.runLiveNext(
                      segment.phase == RunPhase.run
                          ? l10n.runLivePhaseRun
                          : l10n.runLivePhaseWalk,
                      formatRunClock(segment.duration),
                    ),
                    style: label(),
                  ),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: '$time, ${l10n.runSwitchView}',
                    excludeSemantics: true,
                    onTap: () => setState(() => _big = !_big),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _big = !_big),
                      child: Center(
                        child: _big || plan.isEmpty || position == null
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      child: Text(
                                        time,
                                        textScaler: TextScaler.noScaling,
                                        style: EisnType.dots(142, color: text),
                                      ),
                                    ),
                                  ),
                                  if (position != null) ...[
                                    const SizedBox(height: 26),
                                    DotPicture(
                                      size: const Size(348, 30),
                                      dots: _bar(position, text, done, next),
                                    ),
                                  ],
                                ],
                              )
                            : DotPicture(
                                size: const Size.square(340),
                                dots: planRing(
                                  plan,
                                  moving.inMilliseconds / 1000,
                                  done: done,
                                  next: next,
                                  here: EisnNight.text,
                                ),
                                child: Text(
                                  time,
                                  textScaler: TextScaler.noScaling,
                                  style: EisnType.dots(66, color: text),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        label:
                            '${l10n.runLiveDistance}, '
                            '${l10n.runLiveDistanceSpoken(distance)}',
                        excludeSemantics: true,
                        child: _Number(
                          value: distance,
                          label: l10n.runLiveUnitKm,
                          color: text,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Semantics(
                        label:
                            '${l10n.runLivePace}, '
                            '${l10n.runLivePaceSpoken(pace)}',
                        excludeSemantics: true,
                        child: _Number(
                          value: pace,
                          label: l10n.runPerKm,
                          color: text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: NightButton(
                        label: l10n.runLiveFinish,
                        outlined: true,
                        ink: text,
                        height: 84,
                        onPressed: saving ? null : widget.onFinish,
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      flex: 2,
                      child: NightButton(
                        label: paused
                            ? l10n.runLiveResume
                            : l10n.runLivePause,
                        color: paused
                            ? ink.accent
                            : walking
                            ? EisnNight.text
                            : ink.ground,
                        ink: paused
                            ? ink.ground
                            : walking
                            ? ink.walkGround
                            : ink.accent,
                        height: 84,
                        onPressed: saving
                            ? null
                            : paused
                            ? widget.onResume
                            : widget.onPause,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The current block as a row of twenty dots.
  List<Dot> _bar(
    IntervalPosition position,
    Color text,
    Color done,
    Color next,
  ) {
    final share =
        1 -
        position.remaining.inMilliseconds /
            position.segment.duration.inMilliseconds;
    final at = (share * 20).floor().clamp(0, 19);
    return [
      for (var i = 0; i < 20; i++)
        Dot(
          9 + i * 17.3,
          15,
          i == at ? 9 : 5.5,
          i == at
              ? EisnNight.text
              : i < at
              ? done
              : next,
        ),
    ];
  }
}

class _Number extends StatelessWidget {
  const _Number({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          textScaler: TextScaler.noScaling,
          style: EisnType.dots(EisnType.recordValue, color: color),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        label,
        style: EisnType.plain(19, color: color, weight: FontWeight.w400),
      ),
    ],
  );
}
