import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Builds the app theme from design tokens.
///
/// Thin weights with generous letter spacing for text, the dot-matrix face
/// is reserved for numbers and accents (see EIS-5).
abstract final class EisnTheme {
  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        background: EisnColors.darkBackground,
        surface: EisnColors.darkSurface,
        foreground: EisnColors.darkForeground,
        muted: EisnColors.darkMuted,
        dim: EisnColors.darkDim,
      );

  static ThemeData light() => _build(
        brightness: Brightness.light,
        background: EisnColors.lightBackground,
        surface: EisnColors.lightSurface,
        foreground: EisnColors.lightForeground,
        muted: EisnColors.lightMuted,
        dim: EisnColors.lightDim,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color foreground,
    required Color muted,
    required Color dim,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: EisnColors.accent,
      brightness: brightness,
    ).copyWith(
      primary: EisnColors.accent,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: foreground,
      onSurfaceVariant: muted,
      outlineVariant: dim,
    );

    TextStyle style(int step, FontWeight weight, {double spacing = 0}) =>
        TextStyle(
          fontSize: TypeScale.step(step),
          fontWeight: weight,
          letterSpacing: spacing,
          height: 1.25,
          color: foreground,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        displayLarge: style(4, FontWeight.w200, spacing: -1.5),
        displayMedium: style(3, FontWeight.w200, spacing: -1),
        headlineMedium: style(2, FontWeight.w200, spacing: -0.5),
        titleLarge: style(1, FontWeight.w300),
        bodyLarge: style(0, FontWeight.w300, spacing: 0.2),
        bodyMedium: style(0, FontWeight.w300, spacing: 0.2)
            .copyWith(color: muted),
        labelSmall: style(-1, FontWeight.w400, spacing: 0.8)
            .copyWith(color: muted),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: background,
        indicatorColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: TypeScale.step(-1),
            letterSpacing: 0.8,
            fontWeight: FontWeight.w400,
            color: states.contains(WidgetState.selected)
                ? foreground
                : muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? EisnColors.accent
                : muted,
          ),
        ),
      ),
    );
  }
}
