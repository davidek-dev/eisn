import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Builds the app theme from design tokens.
///
/// Thin weights with generous letter spacing for text. The dot-matrix face
/// is reserved for numbers and accents and lives in [NumberTheme], never in
/// the [TextTheme].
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
    final scheme =
        ColorScheme.fromSeed(
          seedColor: EisnColors.accent,
          brightness: brightness,
        ).copyWith(
          primary: EisnColors.accent,
          // White on the accent is only 3.3:1; near-black reaches 6:1.
          onPrimary: EisnColors.darkBackground,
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
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: background,
        indicatorColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: TypeScale.caption,
            letterSpacing: Tracking.label,
            fontWeight: FontWeight.w400,
            color: states.contains(WidgetState.selected) ? foreground : muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: Sizes.icon,
            color: states.contains(WidgetState.selected)
                ? EisnColors.accent
                : muted,
          ),
        ),
      ),
    );
  }
}
