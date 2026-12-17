import 'tokens.dart';

/// Shape of the highlight behind the active icon of the navigation bar.
///
/// All styles share the same spring, stretch and icon pop. Filled styles
/// draw the active icon in the background colour; [ring] keeps it in the
/// accent.
///
/// Several styles exist while the owner picks one on the phone with the
/// debug selector; the others go once the choice is made.
enum NavHighlightStyle {
  /// Rounded square in the accent colour.
  square(
    width: Sizes.navigationHighlight,
    height: Sizes.navigationHighlight,
    radius: Radii.m,
    filled: true,
  ),

  /// Circle in the accent colour. Becomes a stadium while it stretches.
  circle(
    width: Sizes.navigationHighlight,
    height: Sizes.navigationHighlight,
    radius: Radii.pill,
    filled: true,
  ),

  /// Low, wide pill in the accent colour.
  slim(
    width: Sizes.navigationHighlightSlimWidth,
    height: Sizes.navigationHighlightSlimHeight,
    radius: Radii.pill,
    filled: true,
  ),

  /// Accent outline in the shape of [square], no fill.
  ring(
    width: Sizes.navigationHighlight,
    height: Sizes.navigationHighlight,
    radius: Radii.m,
    filled: false,
  );

  const NavHighlightStyle({
    required this.width,
    required this.height,
    required this.radius,
    required this.filled,
  });

  /// Size at rest, before any stretch.
  final double width;
  final double height;

  /// Corner radius; [Radii.pill] for fully rounded ends.
  final double radius;

  /// Whether the shape is filled with the accent, or only outlined.
  final bool filled;
}
