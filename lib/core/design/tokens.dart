import 'dart:math' as math;
import 'dart:ui' show Brightness, Color;

/// Color tokens. Three colour roles from Sanzo Wada's combination 332
/// (coral), everything else is neutral.
///
/// - Accent: the wordmark dot, the active state, one highlight per screen.
///   May carry text: at least 4.5:1 on background and surface. Labels on
///   it use the background of the mode.
/// - Secondary and tertiary: graphics only (charts, progress, category
///   markers), never text. At least 3:1 on background and surface.
///
/// Foreground and muted colors meet WCAG AA (4.5:1) on both the background
/// and the surface of their mode; `test/core/design/tokens_test.dart` and
/// `test/core/design/palette_test.dart` check this. Sources and ratios are
/// in `docs/sources/colour-wada.md`.
abstract final class EisnColors {
  /// Coral Red in dark mode, Scarlet in light mode.
  static const Color darkAccent = Color(0xFFF58E84);
  static const Color lightAccent = Color(0xFFCB2F43);

  /// Dusky Green, lightened at the owner's request.
  static const Color darkSecondary = Color(0xFF48897E);
  static const Color lightSecondary = Color(0xFF307167);

  /// Deep Slate Olive, lightened for dark mode. Very dark in light mode,
  /// close to the text colour: never use it for text.
  static const Color darkTertiary = Color(0xFF596756);
  static const Color lightTertiary = Color(0xFF253122);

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

  /// Thin line for the glass edge.
  static const double hairline = 0.75;

  /// Side of the checkbox square in a session row.
  static const double checkbox = Space.l;

  /// Stroke of the check mark and of outlines on controls.
  static const double controlStroke = 1.5;

  /// Dot of the pulsing loader and of the dotted progress bar.
  static const double loaderDot = Space.m;
  static const double progressDot = Space.s;

  /// Thin track of linear progress bars and sliders.
  static const double progressTrack = Space.xs;

  /// Switch: track and thumb.
  static const double switchWidth = Space.xl + Space.m;
  static const double switchHeight = Space.l + Space.s;
  static const double switchThumb = Space.l;

  /// Progress ring: outer size and stroke.
  static const double ringSize = Space.xxl;
  static const double ringStroke = Space.xs;

  /// Live training widgets (`lib/core/widgets/live/`): outer size and
  /// stroke of the timing ring, and the thin bars of the block strip.
  static const double liveRing = 233;
  static const double liveRingStroke = Space.m;
  static const double liveStrip = Space.s;

  /// Avatar and empty-state icon.
  static const double avatar = Space.xl + Space.s;
  static const double emptyIcon = Space.xxl;

  /// Opacity of the press and drag overlay on sliders.
  static const double overlayOpacity = 0.12;

  /// Largest text scale of a toolbar title. The toolbar has a fixed height,
  /// so beyond this the title would not fit; body content still scales to
  /// 200 %.
  static const double toolbarTitleMaxScale = 1.5;

  /// Small glyphs inside chips, rows and banners.
  static const double glyph = Space.m + Space.xxs;

  /// Drag handle of a bottom sheet.
  static const double sheetHandleWidth = Space.xl;
  static const double sheetHandleHeight = Space.xs;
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

  /// Dark mode drop shadow under the bar and the lens.
  static const Color darkShadow = Color(0x8C000000);

  /// Dark mode lens rim: a feathered light along the inside of the top
  /// edge, and a faint shade along the bottom, so the lens reads as a
  /// raised piece of glass without an outline.
  static const Color darkRimHigh = Color(0x38FFFFFF);
  static const Color darkRimLow = Color(0x2E000000);

  /// Light mode: white at about 72 %.
  static const Color lightFill = Color(0xB8FFFFFF);

  /// Light mode lens: almost opaque white, lifted by a soft shadow.
  static const Color lightLens = Color(0xF2FFFFFF);

  /// Light mode edge: bright at the top, a faint dark line at the bottom.
  static const Color lightEdgeHigh = Color(0xFFFFFFFF);
  static const Color lightEdgeLow = Color(0x1A000000);

  /// Light mode drop shadow under the bar and the lens.
  static const Color lightShadow = Color(0x24000000);

  /// Light mode lens rim: white light at the top, a faint shade at the
  /// bottom. The lens shadow does most of the lifting.
  static const Color lightRimHigh = Color(0xFFFFFFFF);
  static const Color lightRimLow = Color(0x12000000);

  /// Blur of the drop shadow, as a Gaussian sigma.
  static const double shadowBlur = Space.m;

  /// How far the drop shadow sits below the bar.
  static const double shadowOffset = Space.xs;

  /// Blur of the soft shadow under the lens, as a Gaussian sigma. Wide
  /// enough that the lens has no visible edge line.
  static const double lensShadowBlur = Space.s;

  /// How far the lens shadow sits below the lens.
  static const double lensShadowOffset = Space.xxs;

  /// Width of the lens rim before it is feathered. Half of it lies
  /// inside the lens.
  static const double rimWidth = Space.xs;

  /// Feathering of the lens rim, as a Gaussian sigma.
  static const double rimBlur = Space.xxs;

  /// Where the rim light fades out and the rim shade starts, as fractions
  /// of the lens height from the top.
  static const double rimLightEnd = 0.45;
  static const double rimShadeStart = 0.6;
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

/// Levels of the pain traffic light.
enum EisnSignalLevel { green, amber, red }

/// The only place that holds the three signal colours of the pain traffic
/// light (EIS-13). They are not part of the accent, secondary and tertiary
/// roles and are used for the indicator dot only: the level is always also
/// written as text, never carried by colour alone. Each colour keeps at
/// least 3:1 against the background and the surface of its mode, which
/// `test/core/design/components/signal_colors_test.dart` checks.
abstract final class EisnSignal {
  static const Color darkGreen = Color(0xFF5BC389);
  static const Color darkAmber = Color(0xFFF0B24A);
  static const Color darkRed = Color(0xFFFF6B6B);
  static const Color lightGreen = Color(0xFF2E7D4F);
  static const Color lightAmber = Color(0xFF9A5B00);
  static const Color lightRed = Color(0xFFC62828);

  static Color of(Brightness brightness, EisnSignalLevel level) {
    final dark = brightness == Brightness.dark;
    return switch (level) {
      EisnSignalLevel.green => dark ? darkGreen : lightGreen,
      EisnSignalLevel.amber => dark ? darkAmber : lightAmber,
      EisnSignalLevel.red => dark ? darkRed : lightRed,
    };
  }
}
