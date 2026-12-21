import 'dart:ui' show Brightness, Color;

import 'package:flutter/foundation.dart' show immutable;

import 'tokens.dart';

/// The three colour roles of one mode: accent, secondary and tertiary.
///
/// See [EisnColors] for what each role may be used for.
@immutable
class RoleColors {
  const RoleColors({
    required this.accent,
    required this.secondary,
    required this.tertiary,
  });

  /// May carry text: at least 4.5:1 on background and surface.
  final Color accent;

  /// Graphics only, at least 3:1 on background and surface.
  final Color secondary;

  /// Graphics only, at least 3:1 on background and surface.
  final Color tertiary;
}

/// One colour theme the owner can choose (EIS-50): the three colour roles
/// in dark and in light mode, taken from one combination of Sanzo Wada's
/// *A Dictionary of Color Combinations*.
///
/// Backgrounds, text and glass stay neutral and come from [EisnColors] and
/// [Glass]; a palette only supplies the roles. Names, combination numbers,
/// source hex values and every adjustment are listed in
/// `docs/sources/colour-wada.md`. These literals are the only colour
/// literals outside the tokens. `test/core/design/palette_test.dart` checks
/// every palette against WCAG AA in both modes.
@immutable
class AccentPalette {
  const AccentPalette({
    required this.id,
    required this.combination,
    required this.dark,
    required this.light,
  });

  /// Stable key, stored on the device. Never rename an id.
  final String id;

  /// Number of the combination in the book.
  final int combination;

  final RoleColors dark;
  final RoleColors light;

  RoleColors of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

/// The seven themes on offer, coral first.
///
/// Where a combination has no third usable colour (two-colour combination,
/// or the rest is near-black, which reads as text), the tertiary role is
/// the neutral muted colour of the mode. That keeps the three-role rule
/// without inventing a hue the book does not hold. Role colours moved in
/// lightness only (OKLab, hue and chroma kept) until they reach 3:1.
abstract final class Palettes {
  /// Combination 332, the default. Same values as the [EisnColors] accents.
  static const AccentPalette coral = AccentPalette(
    id: 'coral',
    combination: 332,
    dark: RoleColors(
      accent: EisnColors.darkAccent,
      secondary: EisnColors.darkSecondary,
      tertiary: EisnColors.darkTertiary,
    ),
    light: RoleColors(
      accent: EisnColors.lightAccent,
      secondary: EisnColors.lightSecondary,
      tertiary: EisnColors.lightTertiary,
    ),
  );

  /// Combination 277: Spinel Red / Rosolanc Purple, with Olive.
  static const AccentPalette spinel = AccentPalette(
    id: 'spinel',
    combination: 277,
    dark: RoleColors(
      accent: Color(0xFFF27291),
      secondary: Color(0xFF837E31),
      tertiary: EisnColors.darkMuted,
    ),
    light: RoleColors(
      accent: Color(0xFFB73F74),
      secondary: Color(0xFF837E31),
      tertiary: EisnColors.lightMuted,
    ),
  );

  /// Combination 337: Laelia Pink / Violet Carmine, with Vistoris Lake.
  static const AccentPalette laelia = AccentPalette(
    id: 'laelia',
    combination: 337,
    dark: RoleColors(
      accent: Color(0xFFCA92A8),
      // Vistoris Lake #6d4145, lightened (L +0.075).
      secondary: Color(0xFF845659),
      tertiary: EisnColors.darkMuted,
    ),
    light: RoleColors(
      accent: Color(0xFF713B4C),
      secondary: Color(0xFF6D4145),
      tertiary: EisnColors.lightMuted,
    ),
  );

  /// Combination 281: Benzol Green / Antwarp Blue, with Cobalt Green and
  /// Pale Lemon Yellow.
  static const AccentPalette benzol = AccentPalette(
    id: 'benzol',
    combination: 281,
    dark: RoleColors(
      accent: Color(0xFF00978D),
      secondary: Color(0xFF96D1AA),
      tertiary: Color(0xFFFFEFAE),
    ),
    light: RoleColors(
      accent: Color(0xFF007190),
      // Cobalt Green #96d1aa, darkened (L -0.18).
      secondary: Color(0xFF5F9873),
      // Pale Lemon Yellow #ffefae, darkened (L -0.31).
      tertiary: Color(0xFF9B8C4E),
    ),
  );

  /// Combination 284: Sea Green / Dusky Green, with Eugenia Red and Apricot
  /// Yellow.
  static const AccentPalette sea = AccentPalette(
    id: 'sea',
    combination: 284,
    dark: RoleColors(
      accent: Color(0xFF00B49B),
      secondary: Color(0xFFE2625E),
      tertiary: Color(0xFFFFDD00),
    ),
    light: RoleColors(
      accent: Color(0xFF004F46),
      secondary: Color(0xFFE2625E),
      // Apricot Yellow #ffdd00, darkened (L -0.265).
      tertiary: Color(0xFF9F8A08),
    ),
  );

  /// Combination 67, two colours: the other blue is the secondary.
  static const AccentPalette olympic = AccentPalette(
    id: 'olympic',
    combination: 67,
    dark: RoleColors(
      accent: Color(0xFF5A82B3),
      // Dark Tyrian Blue #12354e, lightened (L +0.186).
      secondary: Color(0xFF456884),
      tertiary: EisnColors.darkMuted,
    ),
    light: RoleColors(
      accent: Color(0xFF12354E),
      secondary: Color(0xFF5A82B3),
      tertiary: EisnColors.lightMuted,
    ),
  );

  /// Combination 328: Apricot Orange / Brick Red, with Light Porcelain
  /// Green and Vandyke Brown.
  static const AccentPalette apricot = AccentPalette(
    id: 'apricot',
    combination: 328,
    dark: RoleColors(
      accent: Color(0xFFF68C50),
      secondary: Color(0xFF00908A),
      // Vandyke Brown #4b3317, lightened (L +0.160).
      tertiary: Color(0xFF795E42),
    ),
    light: RoleColors(
      accent: Color(0xFFA84222),
      secondary: Color(0xFF00908A),
      tertiary: Color(0xFF4B3317),
    ),
  );

  /// The choice offered to the owner, in display order.
  static const List<AccentPalette> all = [
    coral,
    spinel,
    laelia,
    benzol,
    sea,
    olympic,
    apricot,
  ];

  static const AccentPalette defaultPalette = coral;

  /// The palette with [id], or [defaultPalette] when [id] is null or no
  /// longer exists (a stored theme that was removed in a later version).
  static AccentPalette byId(String? id) {
    for (final palette in all) {
      if (palette.id == id) return palette;
    }
    return defaultPalette;
  }
}
