import 'dart:math' as math;
import 'dart:ui' show Color;

/// Color tokens. One accent, everything else is neutral.
abstract final class EisnColors {
  /// Molten orange. Used for the wordmark dot, active state and highlights.
  static const Color accent = Color(0xFFFF4F1F);

  static const Color darkBackground = Color(0xFF0A0A0B);
  static const Color darkSurface = Color(0xFF141416);
  static const Color darkForeground = Color(0xFFF2F2F0);
  static const Color darkMuted = Color(0xFF737375);
  static const Color darkDim = Color(0xFF2B2B2E);

  static const Color lightBackground = Color(0xFFF4F3F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightForeground = Color(0xFF121214);
  static const Color lightMuted = Color(0xFF7A7A78);
  static const Color lightDim = Color(0xFFD6D4CF);
}

/// Spacing on the Fibonacci sequence, so neighbouring steps keep the
/// golden ratio.
abstract final class Space {
  static const double xxs = 3;
  static const double xs = 5;
  static const double s = 8;
  static const double m = 13;
  static const double l = 21;
  static const double xl = 34;
  static const double xxl = 55;
  static const double xxxl = 89;
}

abstract final class Radii {
  static const double s = 8;
  static const double m = 13;
  static const double l = 21;
  static const double pill = 999;
}

/// Modular type scale with the golden ratio.
///
/// `TypeScale.step(0)` is body text, positive steps are headings and
/// display numbers, negative steps are captions.
abstract final class TypeScale {
  static const double ratio = 1.618;
  static const double base = 15;

  static double step(int n) => base * math.pow(ratio, n).toDouble();
}
