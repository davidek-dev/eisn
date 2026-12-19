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

  /// Combination 120: pale pink at night, a deep Pompeian red by day.
  static const AccentPalette cameo = AccentPalette(
    name: 'cameo',
    combination: 120,
    dark: NamedColor('Cameo Pink', Color(0xFFE0B3B6)),
    light: NamedColor('Pompeian Red', Color(0xFFAB2439)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
  );

  /// Combination 277: a vivid pink and a rose purple.
  static const AccentPalette spinel = AccentPalette(
    name: 'spinel',
    combination: 277,
    dark: NamedColor('Spinel Red', Color(0xFFF27291)),
    light: NamedColor('Rosolanc Purple', Color(0xFFB73F74)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Olive', Color(0xFF837E31)),
      NamedColor('Dull Violet Black', Color(0xFF1E0E3F)),
    ],
  );

  /// Combination 337: a muted mauve.
  static const AccentPalette laelia = AccentPalette(
    name: 'laelia',
    combination: 337,
    dark: NamedColor('Laelia Pink', Color(0xFFCA92A8)),
    light: NamedColor('Violet Carmine', Color(0xFF713B4C)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Vistoris Lake', Color(0xFF6D4145)),
      NamedColor('Black', Color(0xFF111314)),
    ],
  );

  /// Combination 284: a bright sea green and a deep green.
  static const AccentPalette sea = AccentPalette(
    name: 'sea',
    combination: 284,
    dark: NamedColor('Sea Green', Color(0xFF00B49B)),
    light: NamedColor('Dusky Green', Color(0xFF004F46)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Eugenia Red | A', Color(0xFFE2625E)),
      NamedColor('Apricot Yellow', Color(0xFFFFDD00)),
    ],
  );

  /// Combination 281: a green teal at night, the lagoon blue by day.
  static const AccentPalette benzol = AccentPalette(
    name: 'benzol',
    combination: 281,
    dark: NamedColor('Benzol Green', Color(0xFF00978D)),
    light: NamedColor('Antwarp Blue', Color(0xFF007190)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Pale Lemon Yellow', Color(0xFFFFEFAE)),
      NamedColor('Cobalt Green', Color(0xFF96D1AA)),
    ],
  );

  /// Combination 49: an icy blue at night, a clear blue by day.
  static const AccentPalette frost = AccentPalette(
    name: 'frost',
    combination: 49,
    dark: NamedColor("Pale King's Blue", Color(0xFFA7D4E4)),
    light: NamedColor('Blue', Color(0xFF006EB8)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
  );

  /// Combination 67: a soft blue and a dark navy.
  static const AccentPalette olympic = AccentPalette(
    name: 'olympic',
    combination: 67,
    dark: NamedColor('Olympic Blue', Color(0xFF5A82B3)),
    light: NamedColor('Dark Tyrian Blue', Color(0xFF12354E)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
  );

  /// Combination 288: a golden orange and sepia.
  static const AccentPalette amber = AccentPalette(
    name: 'amber',
    combination: 288,
    dark: NamedColor('Yellow Orange', Color(0xFFF99D1B)),
    light: NamedColor('Sepia', Color(0xFF644B1E)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Taupe Brown', Color(0xFF7A4456)),
      NamedColor('Black', Color(0xFF111314)),
    ],
  );

  /// Combination 328: a soft apricot and brick red.
  static const AccentPalette apricot = AccentPalette(
    name: 'apricot',
    combination: 328,
    dark: NamedColor('Apricot Orange', Color(0xFFF68C50)),
    light: NamedColor('Brick Red', Color(0xFFA84222)),
    darkOnPrimary: EisnColors.darkBackground,
    lightOnPrimary: EisnColors.lightBackground,
    companions: [
      NamedColor('Vandyke Brown', Color(0xFF4B3317)),
      NamedColor('Light Porcelain Green', Color(0xFF00908A)),
    ],
  );

  /// Grouped by hue: the owner's favourites coral and lagoon lead their
  /// groups.
  static const List<AccentPalette> candidates = [
    coral,
    cameo,
    spinel,
    laelia,
    lagoon,
    benzol,
    sea,
    frost,
    olympic,
    ember,
    apricot,
    amber,
  ];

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
