import 'dart:math' as math;
import 'dart:ui' show Color;

/// Color tokens. One accent, everything else is neutral.
///
/// Foreground and muted colors meet WCAG AA (4.5:1) on both the background
/// and the surface of their mode; `test/core/design/tokens_test.dart`
/// checks this.
abstract final class EisnColors {
  /// Molten orange. Used for the wordmark dot, active state and highlights.
  static const Color accent = Color(0xFFFF4F1F);

  static const Color darkBackground = Color(0xFF0A0A0B);
  static const Color darkSurface = Color(0xFF141416);
  static const Color darkForeground = Color(0xFFF2F2F0);
  static const Color darkMuted = Color(0xFF838386);
  static const Color darkDim = Color(0xFF2B2B2E);

  static const Color lightBackground = Color(0xFFF4F3F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightForeground = Color(0xFF121214);
  static const Color lightMuted = Color(0xFF686866);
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

/// Corner radii on the same Fibonacci steps as [Space].
abstract final class Radii {
  static const double xs = Space.xs;
  static const double s = Space.s;
  static const double m = Space.m;
  static const double l = Space.l;
  static const double xl = Space.xl;

  /// Fully rounded ends for chips and pills.
  static const double pill = 999;
}

/// Fixed component sizes.
abstract final class Sizes {
  /// Minimum tap target, from the Material accessibility guidance.
  static const double tapTarget = 48;

  /// Default icon size, on the Fibonacci scale.
  static const double icon = Space.l;

  /// Height of the bottom navigation bar, without the system inset.
  static const double navigationBar = Space.xxl + Space.s;

  /// Stroke of the keyboard focus ring.
  static const double focusOutline = 2;

  /// Icons in the bottom navigation bar. Larger than [icon] because the
  /// bar shows icons only, without labels.
  static const double navigationIcon = 28;

  /// Side of the dot-matrix block behind the active navigation icon, at
  /// rest (44): the icon plus [Space.s] on each side.
  static const double navigationHighlight = navigationIcon + 2 * Space.s;

  /// Dots along each side of the resting block.
  static const int navigationDots = 8;

  /// Distance between dot centres (5.5). Doto spaces its dots a tenth of
  /// the em apart, so this is Doto's pitch at [Space.xxl], and the block
  /// holds a whole number of dots.
  static const double navigationDotPitch = navigationHighlight / navigationDots;

  /// Dot diameter as a fraction of the pitch. 0.8 covers about half of the
  /// block (pi x 0.8^2 / 4 = 0.50), between Doto's dots at weights 700 and
  /// 800, so the field reads as solid enough behind the icon.
  static const double navigationDotFill = 0.8;

  /// Size of the dots under the active icon, as a fraction of the full
  /// dot, so the icon reads clearly over a lighter field.
  static const double navigationDotUnderIcon = 0.5;

  /// Width of the accent outline around the active icon's strokes, so the
  /// icon stays legible where it crosses the gaps between dots.
  static const double navigationIconHalo = Space.xxs / 2;

  /// Crisp copies that trace the icon outline, evenly around the glyph.
  /// Sixteen keep diagonal edges smooth without a blur.
  static const int navigationIconHaloSteps = 16;

  /// Diameter of the eisn. dot under the active navigation icon.
  static const double navigationDot = Space.xs;

  /// Height of the accent light strip along the bottom edge of a backlit
  /// navigation segment.
  static const double navigationLightStrip = 2;

  /// Thin line for glass edges and segment dividers.
  static const double hairline = 0.75;
}

/// Frosted glass for the floating navigation bar.
///
/// The bar blurs what scrolls behind it and lays a translucent fill on
/// top. The selected segment is a lens: a brighter, clearer piece of glass.
/// Fills are chosen so the accent and the foreground keep 3:1 or more
/// against the glass over the background of their mode
/// (`test/core/design/navigation_glass_test.dart` checks this).
abstract final class Glass {
  /// Blur of the content behind the bar, as a Gaussian sigma.
  static const double blur = Space.m;

  /// Dark mode: the surface at about 62 %.
  static const Color darkFill = Color(0x9E141416);

  /// Dark mode lens: white at 10 % over the fill.
  static const Color darkLens = Color(0x1AFFFFFF);

  /// Dark mode edge light at the top of the glass, fading to [darkEdgeLow]
  /// at the bottom.
  static const Color darkEdgeHigh = Color(0x47FFFFFF);
  static const Color darkEdgeLow = Color(0x0DFFFFFF);

  /// Dark mode segment dividers.
  static const Color darkDivider = Color(0x1FFFFFFF);

  /// Dark mode drop shadow under the bar.
  static const Color darkShadow = Color(0x8C000000);

  /// Light mode: white at about 72 %.
  static const Color lightFill = Color(0xB8FFFFFF);

  /// Light mode lens: almost opaque white, lifted by a soft shadow.
  static const Color lightLens = Color(0xF2FFFFFF);

  /// Light mode edge: bright at the top, a faint dark line at the bottom.
  static const Color lightEdgeHigh = Color(0xFFFFFFFF);
  static const Color lightEdgeLow = Color(0x1A000000);

  /// Light mode segment dividers.
  static const Color lightDivider = Color(0x1A000000);

  /// Light mode drop shadow under the bar and the lens.
  static const Color lightShadow = Color(0x24000000);

  /// Blur of the drop shadow, as a Gaussian sigma.
  static const double shadowBlur = Space.m;

  /// How far the drop shadow sits below the bar.
  static const double shadowOffset = Space.xs;

  /// Strongest accent alpha of the backlight, at the bottom edge of the
  /// segment, in dark mode. It fades out at the icon's centre.
  static const double darkBacklight = 0.55;

  /// Light mode backlight: weaker, so the accent icon keeps its contrast
  /// where it reaches into the glow.
  static const double lightBacklight = 0.3;
}

/// Modular type scale with the golden ratio.
///
/// `TypeScale.step(0)` is body text, positive steps are headings and
/// display numbers, negative steps are captions. Half steps (the square
/// root of the ratio) fill the gap where a full step is too coarse, for
/// example captions, which would be unreadable one full step below body.
abstract final class TypeScale {
  static const double ratio = 1.618;
  static const double base = 15;

  static double step(num n) => base * math.pow(ratio, n).toDouble();

  /// Captions and labels: half a step below body text (about 11.8).
  static final double caption = step(-0.5);

  /// Small dot-matrix numbers: half a step above body text (about 19.1).
  /// At body size each dot is about one pixel and the digits read as grey.
  static final double smallNumber = step(0.5);

  /// Hero numbers: three quarters of a step below `displayLarge` (about
  /// 72). A full `displayLarge` (about 103) and then about 91 both felt too
  /// big on the phone.
  static final double displayNumber = step(3.25);
}

/// Line heights, as multiples of the font size.
abstract final class Leading {
  /// Large display numbers and headlines sit tight.
  static const double display = 1.1;

  /// Titles and short labels.
  static const double title = 1.3;

  /// Running text breathes on the golden ratio.
  static const double body = TypeScale.ratio;
}

/// Letter spacing in logical pixels. Thin weights need air at small sizes
/// and tighter tracking at display sizes.
abstract final class Tracking {
  static const double display = -1.5;
  static const double headline = -0.5;
  static const double none = 0;
  static const double body = 0.2;
  static const double label = 0.8;
}
