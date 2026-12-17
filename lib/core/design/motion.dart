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

  /// Scale of a selected icon, such as the active navigation item.
  static const double selectedIconScale = 1.15;

  /// [duration], or zero when the platform asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
