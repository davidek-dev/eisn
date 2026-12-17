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

  /// Extra width of the navigation pill halfway through a move, as a
  /// fraction of its rest width. The pill stretches toward where it is
  /// going and settles back.
  static const double pillStretch = 0.4;

  /// Peak scale of an icon when it becomes selected. It pops to this size
  /// and returns to 1 as the pill arrives.
  static const double iconPop = 1.12;

  /// [duration], or zero when the platform asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
