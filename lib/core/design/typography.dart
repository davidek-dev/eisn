import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The dot-matrix face, for small and medium numbers and short accents.
///
/// Doto by Óliver Lalan, SIL Open Font License 1.1, bundled under
/// `assets/fonts/doto/`. It is a single variable font, so the weight and
/// roundness axes are set through [FontVariation]; `fontWeight` alone does
/// not move the axis on every platform.
///
/// Dot-matrix glyphs carry little ink, so thin dots read as grey at number
/// sizes. The smaller the number, the heavier the dots. Weights were
/// picked from candidates on the Pixel 9 Pro in both modes.
abstract final class DotMatrix {
  static const String fontFamily = 'Doto';

  /// Dot weight of [NumberTheme.large].
  static const FontWeight largeWeight = FontWeight.w600;

  /// Dot weight of [NumberTheme.small].
  static const FontWeight smallWeight = FontWeight.w700;

  /// Value of the `ROND` axis (0 square dots to 100 round dots).
  static const double roundness = 100;

  /// Sets [weight] both as `fontWeight` and on the `wght` axis (100 to 900),
  /// so the two never drift apart.
  static TextStyle style({
    required double fontSize,
    required FontWeight weight,
    Color? color,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    fontWeight: weight,
    fontVariations: [
      FontVariation('wght', weight.value.toDouble()),
      const FontVariation('ROND', roundness),
    ],
    // No `tabularFigures()`: Doto has no GSUB table, so the feature has no
    // effect. Its digits all have the same advance width (600 units).
    height: Leading.display,
    letterSpacing: Tracking.none,
    color: color,
  );
}

/// Number styles, carried by the theme so they pick up the foreground color
/// of the current mode.
///
/// [large] and [small] use the [DotMatrix] face. [display] uses the thin
/// text face instead, because dot-matrix digits lose legibility at hero
/// sizes. Digits do not jump as values change: [display] asks for tabular
/// figures, and the [DotMatrix] digits share one width by design.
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
  /// Pass the foreground colour of the mode: dot-matrix digits are too
  /// faint in a muted colour.
  factory NumberTheme.withColor(Color color) => NumberTheme(
    display: TextStyle(
      fontSize: TypeScale.displayNumber,
      fontWeight: FontWeight.w200,
      fontFeatures: const [FontFeature.tabularFigures()],
      height: Leading.display,
      letterSpacing: Tracking.display,
      color: color,
    ),
    large: DotMatrix.style(
      fontSize: TypeScale.step(2),
      weight: DotMatrix.largeWeight,
      color: color,
    ),
    small: DotMatrix.style(
      fontSize: TypeScale.smallNumber,
      weight: DotMatrix.smallWeight,
      color: color,
    ),
  );

  /// The hero number of a screen, such as today's distance. Thin text face,
  /// same family, weight, leading and tracking as `displayLarge`, three
  /// quarters of a step smaller ([TypeScale.displayNumber], about 72).
  final TextStyle display;

  /// Secondary metrics, such as pace or sets. Dot-matrix.
  final TextStyle large;

  /// Inline numbers and short accents next to body text. Dot-matrix.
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
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NumberTheme &&
          other.display == display &&
          other.large == large &&
          other.small == small;

  @override
  int get hashCode => Object.hash(display, large, small);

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
