import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The dot-matrix face, for numbers and short accents only.
///
/// Doto by Óliver Lalan, SIL Open Font License 1.1, bundled under
/// `assets/fonts/doto/`. It is a single variable font, so the weight and
/// roundness axes are set through [FontVariation]; `fontWeight` alone does
/// not move the axis on every platform.
abstract final class DotMatrix {
  static const String fontFamily = 'Doto';

  /// Value of the `wght` axis (100 to 900). Thin dots, legible at
  /// display sizes.
  static const double weight = 300;

  /// Value of the `ROND` axis (0 square dots to 100 round dots).
  static const double roundness = 100;

  static TextStyle style({required double fontSize, Color? color}) => TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    fontWeight: FontWeight.w300,
    fontVariations: const [
      FontVariation('wght', weight),
      FontVariation('ROND', roundness),
    ],
    fontFeatures: const [FontFeature.tabularFigures()],
    height: Leading.display,
    letterSpacing: Tracking.none,
    color: color,
  );
}

/// Dot-matrix styles for numbers, carried by the theme so they pick up the
/// foreground color of the current mode.
///
/// Read them with `NumberTheme.of(context)`.
@immutable
class NumberTheme extends ThemeExtension<NumberTheme> {
  const NumberTheme({
    required this.display,
    required this.large,
    required this.small,
  });

  /// Builds the number styles in [color] on the golden-ratio type scale.
  factory NumberTheme.withColor(Color color) => NumberTheme(
    display: DotMatrix.style(fontSize: TypeScale.step(4), color: color),
    large: DotMatrix.style(fontSize: TypeScale.step(2), color: color),
    small: DotMatrix.style(fontSize: TypeScale.step(0), color: color),
  );

  /// The hero number of a screen, such as today's distance.
  final TextStyle display;

  /// Secondary metrics, such as pace or sets.
  final TextStyle large;

  /// Inline numbers and short accents next to body text.
  final TextStyle small;

  static NumberTheme of(BuildContext context) =>
      Theme.of(context).extension<NumberTheme>()!;

  @override
  NumberTheme copyWith({
    TextStyle? display,
    TextStyle? large,
    TextStyle? small,
  }) => NumberTheme(
    display: display ?? this.display,
    large: large ?? this.large,
    small: small ?? this.small,
  );

  @override
  NumberTheme lerp(covariant NumberTheme? other, double t) {
    if (other == null) return this;
    return NumberTheme(
      display: TextStyle.lerp(display, other.display, t)!,
      large: TextStyle.lerp(large, other.large, t)!,
      small: TextStyle.lerp(small, other.small, t)!,
    );
  }
}
