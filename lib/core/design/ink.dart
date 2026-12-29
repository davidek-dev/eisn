import 'package:material_ui/material_ui.dart';

import 'contrast.dart';
import 'tokens.dart';
import 'typography.dart';

/// Every shade of the redesign, derived from the chosen colour theme.
///
/// Black means looking, a full colour means something is recording. All
/// shades that belong to a theme are mixed from its three role colours, so
/// charts, recording screens and the highest goal follow the theme. Only the
/// greys and the four metals ([EisnNight], [EisnMetals]) are fixed.
@immutable
class Shades {
  Shades._(ColorScheme scheme)
    : accent = scheme.primary,
      ground = EisnColors.darkBackground,
      secondary = scheme.secondary,
      tertiary = scheme.tertiary;

  factory Shades.of(BuildContext context) => Shades._(Theme.of(context).colorScheme);

  final Color accent;
  final Color ground;

  /// Graphics only, see `.claude/rules/ui.md`.
  final Color secondary;
  final Color tertiary;

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  /// Accent in the background: past values, the body of a column.
  late final Color accentMid = _mix(accent, ground, 0.4);
  late final Color accentLow = _mix(accent, ground, 0.55);

  /// Not yet reached, drawn on a full accent ground.
  late final Color onAccentNext = _mix(accent, ground, 0.24);

  /// Ground of a walking break.
  late final Color walkGround = _mix(accent, ground, 0.72);

  /// Done, and everything about routine and stretching.
  late final Color calm = _mix(secondary, Colors.white, 0.18);
  late final Color calmPale = _mix(secondary, Colors.white, 0.68);
  late final Color calmLow = _mix(secondary, ground, 0.4);
  late final Color calmGround = _mix(secondary, ground, 0.68);
  late final Color onCalmNext = _mix(calm, ground, 0.34);

  /// Text on [color]: black or white, whichever reads better.
  Color on(Color color) =>
      contrastRatio(ground, color) >= contrastRatio(EisnNight.text, color)
      ? ground
      : EisnNight.text;

  /// Sleep, warm-up and other quiet things.
  late final Color rest = _mix(tertiary, Colors.white, 0.32);
}

/// Fixed greys of the dark design.
abstract final class EisnNight {
  static const Color raised = Color(0xFF1C1C1F);
  static const Color selected = Color(0xFF242428);
  static const Color text = EisnColors.darkForeground;
  static const Color quiet = Color(0xFF9A9A9E);
  static const Color faint = Color(0xFF4A4A50);
  static const Color dust = Color(0xFF3A3A3F);
  static const Color planned = Color(0xFFC9C9C6);
  static const Color missed = Color(0xFF6A6A70);
  static const Color outline = Color(0xFF77777D);
}

/// Text sizes of the redesign. Thin type for words, dots for results.
abstract final class EisnType {
  static const double hero = 60;
  static const double result = 72;
  static const double panel = 52;
  static const double big = 44;
  static const double value = 28;
  static const double tile = 32;
  static const double row = 24;
  static const double head = 32;
  static const double title = 34;
  static const double recordHead = 54;
  static const double recordValue = 58;
  static const double lead = 20;
  static const double body = 17;
  static const double small = 16;

  /// Thin words and times.
  static TextStyle thin(double size, {Color color = EisnNight.text}) =>
      TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w200,
        height: 1.05,
        letterSpacing: -size * 0.02,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      );

  /// Labels and running text.
  static TextStyle plain(
    double size, {
    Color color = EisnNight.text,
    FontWeight weight = FontWeight.w300,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    height: 1.25,
    color: color,
  );

  /// Results in dots.
  static TextStyle dots(double size, {Color color = EisnNight.text}) =>
      DotMatrix.style(
        fontSize: size,
        weight: FontWeight.w800,
        color: color,
      ).copyWith(height: 1, letterSpacing: -size * 0.05);
}

/// The metals of the goals: waiting, quiet, lit and hot. Fixed, except the
/// highest one: "eisn." takes the accent of the theme.
abstract final class EisnMetals {
  static const goldLight = Color(0xFFE2B04A);

  static const List<Color> kupfr = [
    Color(0xFF4A2C21),
    Color(0xFF7E4632),
    Color(0xFFD98A6E),
    Color(0xFFFFE6DB),
  ];
  static const List<Color> bronz = [
    Color(0xFF3A2E17),
    Color(0xFF7A5F2E),
    Color(0xFFCFA558),
    Color(0xFFFFF1CC),
  ];
  static const List<Color> silbr = [
    Color(0xFF33373C),
    Color(0xFF737A82),
    Color(0xFFC4CBD1),
    Color(0xFFFFFFFF),
  ];
  static const List<Color> gold = [
    Color(0xFF4A3405),
    Color(0xFF9A6A08),
    Color(0xFFF2B52C),
    Color(0xFFFFF6D0),
  ];

  /// "eisn." on black.
  static List<Color> eisn(Shades shades) => [
    shades.walkGround,
    shades.accentMid,
    shades.accent,
    const Color(0xFFFFFFFF),
  ];

  /// "eisn." on a full accent ground, while it is unlocked.
  static List<Color> eisnOnAccent(Shades shades) => [
    shades.onAccentNext,
    shades.accentLow,
    shades.ground,
    const Color(0xFFFFFFFF),
  ];
}
