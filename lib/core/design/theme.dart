import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'tokens.dart';
import 'typography.dart';

/// Builds the app theme from design tokens.
///
/// Thin weights with generous letter spacing for text. The dot-matrix face
/// is reserved for numbers and accents and lives in [NumberTheme], never in
/// the [TextTheme].
abstract final class EisnTheme {
  /// The dark theme in the colours of [palette] (coral by default).
  static ThemeData dark([AccentPalette palette = Palettes.coral]) => _build(
    brightness: Brightness.dark,
    background: EisnColors.darkBackground,
    surface: EisnColors.darkSurface,
    foreground: EisnColors.darkForeground,
    muted: EisnColors.darkMuted,
    dim: EisnColors.darkDim,
    accent: palette.dark.accent,
    secondary: palette.dark.secondary,
    tertiary: palette.dark.tertiary,
  );

  /// The light theme in the colours of [palette] (coral by default).
  static ThemeData light([AccentPalette palette = Palettes.coral]) => _build(
    brightness: Brightness.light,
    background: EisnColors.lightBackground,
    surface: EisnColors.lightSurface,
    foreground: EisnColors.lightForeground,
    muted: EisnColors.lightMuted,
    dim: EisnColors.lightDim,
    accent: palette.light.accent,
    secondary: palette.light.secondary,
    tertiary: palette.light.tertiary,
  );

  /// [base] on the full colour [ground] with everything in [ink], while a
  /// training is recorded.
  static ThemeData recording(ThemeData base, Color ground, Color ink) {
    final soft = Color.lerp(ink, ground, 0.72)!;
    return base.copyWith(
      scaffoldBackgroundColor: ground,
      colorScheme: base.colorScheme.copyWith(
        primary: ink,
        onPrimary: ground,
        secondary: ink,
        tertiary: ink,
        surface: ground,
        onSurface: ink,
        onSurfaceVariant: ink,
        outlineVariant: soft,
      ),
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      extensions: [NumberTheme.withColor(ink)],
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color foreground,
    required Color muted,
    required Color dim,
    required Color accent,
    required Color secondary,
    required Color tertiary,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
        ).copyWith(
          primary: accent,
          // Labels on the accent use the background of the mode.
          onPrimary: background,
          // Graphics only, never text: see [EisnColors].
          secondary: secondary,
          tertiary: tertiary,
          surface: surface,
          onSurface: foreground,
          onSurfaceVariant: muted,
          outlineVariant: dim,
        );

    TextStyle style(
      double size,
      FontWeight weight, {
      required double height,
      double spacing = Tracking.none,
    }) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: spacing,
      height: height,
      color: foreground,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      // Never tint a plain app bar when content scrolls under it.
      appBarTheme: const AppBarTheme(
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      extensions: [NumberTheme.withColor(foreground)],
      textTheme: TextTheme(
        displayLarge: style(
          TypeScale.step(4),
          FontWeight.w200,
          height: Leading.display,
          spacing: Tracking.display,
        ),
        displayMedium: style(
          TypeScale.step(3),
          FontWeight.w200,
          height: Leading.display,
          spacing: Tracking.display,
        ),
        headlineMedium: style(
          TypeScale.step(2),
          FontWeight.w200,
          height: Leading.title,
          spacing: Tracking.headline,
        ),
        titleLarge: style(
          TypeScale.step(1),
          FontWeight.w300,
          height: Leading.title,
        ),
        bodyLarge: style(
          TypeScale.step(0),
          FontWeight.w300,
          height: Leading.body,
          spacing: Tracking.body,
        ),
        bodyMedium: style(
          TypeScale.step(0),
          FontWeight.w300,
          height: Leading.body,
          spacing: Tracking.body,
        ).copyWith(color: muted),
        labelSmall: style(
          TypeScale.caption,
          FontWeight.w400,
          height: Leading.title,
          spacing: Tracking.label,
        ).copyWith(color: muted),
      ),
    );
  }
}
