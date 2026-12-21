import 'package:flutter/widgets.dart';

/// Motion tokens. Short, purposeful, never decorative.
///
/// Elements that enter decelerate (ease out), elements that leave
/// accelerate (ease in). Respect `MediaQuery.disableAnimations` in widgets.
abstract final class Motion {
  /// Feedback on a tap: checkbox, button press, toggle.
  static const Duration fast = Duration(milliseconds: 150);

  /// State changes inside a screen: expand, swap, reorder.
  static const Duration base = Duration(milliseconds: 240);

  /// Page-level transitions and sheets.
  static const Duration slow = Duration(milliseconds: 360);

  /// The startup animation, from the static e. of the system splash to the
  /// eisn. wordmark. Plays at the display refresh rate from continuous
  /// time; the phases are in [StartupPhases].
  static const Duration startup = Duration(milliseconds: 1800);

  /// How long the finished eisn. wordmark stays alone before the hand-over
  /// to the home screen. It starts only once the intro is over and the
  /// preload is done, so it never hides a delay and is skipped on a tap or
  /// with reduced motion.
  static const Duration startupHold = Duration(milliseconds: 450);

  /// The cross-fade from the startup animation to the home screen.
  static const Duration startupFade = slow;

  /// One calm pulse of the loader while data is still loading, close to
  /// the pace of an easy run (draft 13).
  static const Duration startupLoaderPeriod = Duration(milliseconds: 1400);

  /// One clock tick of a live training screen. The timing ring sweeps over
  /// this time so it moves smoothly between two updates.
  static const Duration tick = Duration(seconds: 1);

  /// How long a toast stays before it hides itself.
  static const Duration toast = Duration(seconds: 4);

  /// How far the loader dot shrinks and fades at the low point of a pulse,
  /// as fractions of its full size and opacity.
  static const double dotPulse = 0.35;
  static const double dotFade = 0.5;

  /// How far the skeleton placeholder breathes toward the surface colour.
  static const double skeletonDepth = 0.6;

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve move = Curves.easeInOutCubic;

  /// Spring for the navigation pill: settles in about 340 ms with a slight
  /// overshoot.
  static final SpringDescription navigationSpring =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 340),
        bounce: 0.25,
      );

  /// Largest extra width of the moving navigation pill, as a fraction of
  /// its rest width. The pill stretches toward where it is going and
  /// settles back as it slows down.
  static const double pillStretch = 0.4;

  /// Speed of the navigation pill, in items per second, at which it
  /// reaches full stretch. About the peak speed of a one-item move on
  /// [navigationSpring], so every move stretches fully once.
  static const double pillStretchVelocity = 8;

  /// Peak scale of an icon when it becomes selected. It pops to this size
  /// as the pill slides onto it and returns to 1 as the pill settles.
  static const double iconPop = 1.12;

  /// How much the glass lens flattens at full stretch, as a fraction of its
  /// height, so it keeps its volume while it stretches.
  static const double lensSquash = 0.12;

  /// [duration], or zero when the platform asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Phases of the startup animation as intervals of [Motion.startup]
/// (0 to 1). They overlap on purpose, so it reads as one movement.
///
/// At 1.8 s: the solid e. resolves into dots (180 to 500 ms), the coral dot
/// opens into a dot-matrix halo (320 to 1120 ms), the e slides and shrinks
/// to where eisn. starts while the wordmark grows out (630 to 1530 ms) and
/// the dot travels to its place after the n, shrinking to its small size
/// (1040 to 1800 ms).
abstract final class StartupPhases {
  /// The solid e. gives way to the dot-matrix e of the same shape.
  static const Interval solidFade = Interval(
    0.10,
    0.28,
    curve: Curves.easeInOut,
  );

  /// The halo opens from the dot.
  static const Interval haloGrow = Interval(
    0.18,
    0.62,
    curve: Curves.easeOutCubic,
  );

  /// The halo fades out.
  static const Interval haloFade = Interval(
    0.50,
    0.90,
    curve: Curves.easeInOut,
  );

  /// The dot-matrix e slides and shrinks onto the first letter.
  static const Interval eMove = Interval(
    0.35,
    0.80,
    curve: Curves.easeInOutCubic,
  );

  /// The dot-matrix e fades out as the wordmark takes over.
  static const Interval eFade = Interval(0.60, 0.82, curve: Curves.easeInOut);

  /// The wordmark grows out of the e.
  static const Interval wordmark = Interval(
    0.50,
    0.85,
    curve: Curves.easeOutCubic,
  );

  /// The dot travels to the end of the wordmark and shrinks.
  static const Interval dotMove = Interval(
    0.58,
    1.0,
    curve: Curves.easeInOutCubic,
  );

  /// Outer radius of the halo, in logical pixels.
  static const double haloRadius = 76;

  /// Loader disc radius as a multiple of the wordmark dot radius.
  static const double loaderDiscRatio = 3.2;

  /// Wordmark scale at the start of [wordmark].
  static const double wordmarkFromScale = 0.94;
}
