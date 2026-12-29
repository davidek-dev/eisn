import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/dots.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/goal.dart';
import 'goal_shapes.dart';

/// The colours of a metal; "eisn." follows the theme.
List<Color> metalColors(Metal metal, Shades shades, {bool onAccent = false}) =>
    switch (metal) {
      Metal.kupfr => EisnMetals.kupfr,
      Metal.bronz => EisnMetals.bronz,
      Metal.silbr => EisnMetals.silbr,
      Metal.gold => EisnMetals.gold,
      Metal.eisn =>
        onAccent ? EisnMetals.eisnOnAccent(shades) : EisnMetals.eisn(shades),
    };

/// A small still picture of a goal, for the overview.
class GoalPicture extends StatelessWidget {
  const GoalPicture({
    super.key,
    required this.goal,
    required this.metal,
    required this.progress,
    required this.reached,
  });

  final Goal goal;
  final Metal metal;
  final double progress;

  /// Whether at least the first step is reached; else it stays dim.
  final bool reached;

  @override
  Widget build(BuildContext context) {
    final colors = metalColors(metal, Shades.of(context));
    // Beyond silbr. a small picture would be a blur.
    final size = goal == Goal.distance
        ? metal.index
        : metal.index.clamp(0, 2);
    return DotPicture(
      size: const Size.square(104),
      dots: [
        for (final (x, y, r, level) in goalCells(goal, progress, 0.6, size))
          Dot(
            52 + x * 46,
            52 + y * 46,
            r * 46 < 0.5 ? 0.5 : r * 46,
            reached
                ? colors[level]
                : level == 0
                ? EisnNight.faint
                : colors[level.clamp(0, 2)],
          ),
      ],
    );
  }
}

/// A goal on the whole page: the unlock moment, and tapping plays it again.
/// "eisn." turns the page into the accent of the theme.
class GoalMoment extends StatefulWidget {
  const GoalMoment({
    super.key,
    required this.goal,
    required this.step,
    required this.buttonLabel,
    required this.onDone,
    this.children = const [],
    this.onClimb,
  });

  final Goal goal;
  final GoalStep step;
  final String buttonLabel;
  final VoidCallback onDone;

  /// Between the title and the button, for the metals of a ladder.
  final List<Widget> children;

  /// Called shortly before the shock wave, so a sound that climbs for
  /// 0.4 seconds lands on it. Not called with reduced motion.
  final VoidCallback? onClimb;

  @override
  State<GoalMoment> createState() => _GoalMomentState();
}

class _GoalMomentState extends State<GoalMoment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: unlockDuration,
  )..addListener(_feel);

  /// The shock wave can be felt, once per play.
  bool _struck = false;
  bool _climbed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    }
  }

  @override
  void didUpdateWidget(GoalMoment old) {
    super.didUpdateWidget(old);
    if (old.goal != widget.goal || old.step != widget.step) _play();
  }

  void _play() {
    _struck = false;
    _climbed = false;
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
    } else {
      _time.forward(from: 0);
    }
  }

  void _feel() {
    final at = _time.value * unlockLength;
    if (!_climbed && at >= 51) {
      _climbed = true;
      if (_time.isAnimating) widget.onClimb?.call();
    }
    if (_struck || at < 58) return;
    _struck = true;
    if (_time.isAnimating && widget.onClimb == null) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shades = Shades.of(context);
    final top = widget.step.metal == Metal.eisn;
    final ground = top ? shades.accent : shades.ground;
    final ink = top ? shades.ground : EisnNight.text;
    final colors = metalColors(widget.step.metal, shades, onAccent: true);
    return Scaffold(
      backgroundColor: ground,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: l10n.goalPlayAgain,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _play,
                  child: AnimatedBuilder(
                    animation: _time,
                    builder: (context, _) => SizedBox.expand(
                      child: CustomPaint(
                        painter: _MomentPainter(
                          goal: widget.goal,
                          metal: widget.step.metal,
                          time: _time.value * unlockLength,
                          colors: colors,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                nightGutter,
                Space.s,
                nightGutter,
                Space.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      l10n.goalStepTitle(widget.goal, widget.step),
                      style: EisnType.thin(38, color: ink),
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.goalStepLine(widget.goal, widget.step),
                          style: EisnType.plain(18, color: ink),
                        ),
                      ),
                      Text(
                        l10n.metalName(widget.step.metal),
                        style: EisnType.plain(
                          18,
                          color: top ? ink : colors[2],
                        ),
                      ),
                    ],
                  ),
                  ...widget.children,
                  const SizedBox(height: Space.l),
                  NightButton(
                    label: widget.buttonLabel,
                    color: ink,
                    ink: ground,
                    onPressed: widget.onDone,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MomentPainter extends CustomPainter {
  const _MomentPainter({
    required this.goal,
    required this.metal,
    required this.time,
    required this.colors,
  });

  final Goal goal;
  final Metal metal;
  final double time;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final d in unlockDots(
      goal,
      metal,
      time,
      colors: colors,
      center: size.width / 2,
      middle: size.height / 2,
      size: size.shortestSide * 0.415,
    )) {
      paint.color = d.color;
      canvas.drawCircle(Offset(d.x, d.y), d.r, paint);
    }
  }

  @override
  bool shouldRepaint(_MomentPainter old) =>
      old.time != time || old.goal != goal || old.metal != metal;
}

extension GoalTexts on AppLocalizations {
  /// "kupfr." and so on, always with the dot.
  String metalName(Metal metal) => '${metal.name}.';

  String goalName(Goal goal) => goalNames(goal.name);

  /// The amount of a step as a title, such as "10 runs".
  String goalStepTitle(Goal goal, GoalStep step) {
    final n = step.amount.round();
    return switch (goal) {
      Goal.distance => switch (step.metal) {
        Metal.kupfr => planDistance5k,
        Metal.bronz => planDistance10k,
        Metal.silbr => planDistanceHalf,
        Metal.gold => planDistanceMarathon,
        Metal.eisn => goalLongDistance,
      },
      Goal.runs => goalRuns(n),
      Goal.weeks => goalWeeks('$n'),
      Goal.nonStop => goalNonStop('$n'),
      Goal.places => goalPlace(step.metal.name),
      Goal.newWays => goalRoutes(n),
      Goal.sameLoop => goalTimes(n),
      Goal.afterDark => goalNightRuns(n),
      Goal.beforeSunrise => goalEarlyRuns(n),
      Goal.routine => goalRoutines(n),
      Goal.hours => goalHours('$n'),
      Goal.likeAClock => goalWithin(n),
      Goal.wellRested => goalNights(n),
      _ => goalName(goal),
    };
  }

  String goalStepLine(Goal goal, GoalStep step) => goal == Goal.places
      ? goalFromHamburg(step.amount.round())
      : goalLines(goal.name);

  /// How far a goal is from its next step, such as "16 of 50".
  String goalProgressText(GoalProgress p) {
    final next = p.next;
    if (next == null) return goalDone;
    final amount = p.amount;
    if (amount == null) return goalNothingYet;
    String plain(double v) =>
        v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
    return p.goal.smallerIsBetter
        ? goalBest(plain(amount))
        : goalOf(plain(amount), plain(next.amount));
  }
}
