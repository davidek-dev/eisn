import 'package:material_ui/material_ui.dart';

import 'contrast.dart';
import 'nav_glass.dart';
import 'tokens.dart';

/// A colour with the name its source gives it.
@immutable
class NamedColor {
  const NamedColor(this.name, this.color);

  final String name;
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is NamedColor && other.name == name && other.color == color;

  @override
  int get hashCode => Object.hash(name, color);
}

/// The accent of the app in both modes, with the label colour on it.
///
/// Everything else (backgrounds, text, glass) stays neutral and comes from
/// [EisnColors] and [Glass].
@immutable
class AccentPalette {
  const AccentPalette({
    required this.name,
    required this.dark,
    required this.light,
    required this.darkOnPrimary,
    required this.lightOnPrimary,
    this.combination,
    this.companions = const [],
  });

  /// Short lowercase name, shown in the debug palette picker.
  final String name;

  /// Number of the combination in Sanzo Wada's *A Dictionary of Color
  /// Combinations*, or null for a palette not taken from the book.
  final int? combination;

  /// Accent in dark mode.
  final NamedColor dark;

  /// Accent in light mode.
  final NamedColor light;

  /// Labels on the accent in dark mode.
  final Color darkOnPrimary;

  /// Labels on the accent in light mode.
  final Color lightOnPrimary;

  /// The other colours of the combination. Shown in the picker only, not
  /// used by the theme.
  final List<NamedColor> companions;

  Color accent(Brightness brightness) =>
      (brightness == Brightness.dark ? dark : light).color;

  Color onPrimary(Brightness brightness) =>
      brightness == Brightness.dark ? darkOnPrimary : lightOnPrimary;
}

/// The current accent and the candidates from Sanzo Wada (EIS-37).
///
/// Names, combination numbers and hex values are taken unchanged from the
/// source listed in `docs/sources/colour-wada.md`; neither accent of a
/// candidate is adjusted for contrast. Each candidate uses the lighter
/// colour of its combination in dark mode and a darker colour of the same
/// hue family in light mode, so both modes keep at least 4.5:1
/// (`test/core/design/palette_test.dart` checks this).
abstract final class Palettes {
  /// The molten orange the app ships with. The same accent in both modes;
  /// it reaches only about 3:1 on the light background.
  static const AccentPalette current = AccentPalette(
    name: 'current',
    dark: NamedColor('molten orange', EisnColors.accent),
    light: NamedColor('molten orange', EisnColors.accent),
    // White on the accent is only 3.3:1; near-black reaches 6:1.
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.darkBackground,
  );

  /// Combination 285: a warm orange close to the current one.
  static const AccentPalette ember = AccentPalette(
    name: 'ember',
    combination: 285,
    dark: NamedColor('Peach Red', Color(0xFFF15A30)),
    light: NamedColor('Burnt Sienna', Color(0xFFAE5224)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Light Brown Drab', Color(0xFFB59392)),
      NamedColor('Turquoise Green', Color(0xFFB5DECC)),
    ],
  );

  /// Combination 208: a calm teal.
  static const AccentPalette lagoon = AccentPalette(
    name: 'lagoon',
    combination: 208,
    dark: NamedColor('Green Blue', Color(0xFF099197)),
    light: NamedColor('Antwarp Blue', Color(0xFF007190)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [NamedColor('Sulpher Yellow', Color(0xFFF5ECC2))],
  );

  /// Combination 332: a soft coral at night, scarlet by day.
  static const AccentPalette coral = AccentPalette(
    name: 'coral',
    combination: 332,
    dark: NamedColor('Coral Red', Color(0xFFF58E84)),
    light: NamedColor('Scarlet', Color(0xFFCB2F43)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Deep Slate Olive', Color(0xFF253122)),
      NamedColor('Dusky Green', Color(0xFF004F46)),
    ],
  );

  static const List<AccentPalette> candidates = [ember, lagoon, coral];

  /// [current] first, then the [candidates].
  static const List<AccentPalette> all = [current, ...candidates];
}

/// WCAG contrast ratios of a palette's accent in one mode.
@immutable
class PaletteContrast {
  const PaletteContrast({
    required this.background,
    required this.surface,
    required this.glass,
    required this.lens,
    required this.onPrimary,
  });

  /// Computes the ratios against the neutral colours of [brightness]. The
  /// glass and the lens are composited over the plain background.
  factory PaletteContrast.of(AccentPalette palette, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark
        ? EisnColors.darkBackground
        : EisnColors.lightBackground;
    final surface = dark ? EisnColors.darkSurface : EisnColors.lightSurface;
    final colors = GlassColors.of(brightness);
    final glass = Color.alphaBlend(colors.fill, background);
    final lens = Color.alphaBlend(colors.lens, glass);
    final accent = palette.accent(brightness);
    return PaletteContrast(
      background: contrastRatio(accent, background),
      surface: contrastRatio(accent, surface),
      glass: contrastRatio(accent, glass),
      lens: contrastRatio(accent, lens),
      onPrimary: contrastRatio(palette.onPrimary(brightness), accent),
    );
  }

  /// Text minimum of WCAG AA (1.4.3).
  static const double text = 4.5;

  /// Icon and large text minimum of WCAG AA (1.4.11, 1.4.3).
  static const double graphic = 3;

  /// Accent on the scaffold background.
  final double background;

  /// Accent on the surface.
  final double surface;

  /// Accent icon on the navigation glass.
  final double glass;

  /// Accent icon on the selected-tab lens.
  final double lens;

  /// Label colour on the accent.
  final double onPrimary;

  /// Whether the accent can carry text, icons on the glass and labels.
  bool get passes =>
      background >= text &&
      surface >= text &&
      glass >= graphic &&
      lens >= graphic &&
      onPrimary >= text;
}
