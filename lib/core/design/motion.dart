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

  /// Longest tail of the moving eisn. dot, as a fraction of one item's
  /// width. The dot draws out into a drop and settles round.
  static const double dotStretch = 0.6;

  /// How much the moving eisn. dot thins at full stretch.
  static const double dotSquash = 0.3;

  /// [duration], or zero when the platform asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
