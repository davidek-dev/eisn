import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'nav_highlight_style.dart';
import 'tokens.dart';

/// The [Glass] colours of one brightness.
@immutable
class GlassColors {
  const GlassColors({
    required this.fill,
    required this.lens,
    required this.edgeHigh,
    required this.edgeLow,
    required this.divider,
    required this.shadow,
    required this.backlight,
  });

  factory GlassColors.of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static const GlassColors dark = GlassColors(
    fill: Glass.darkFill,
    lens: Glass.darkLens,
    edgeHigh: Glass.darkEdgeHigh,
    edgeLow: Glass.darkEdgeLow,
    divider: Glass.darkDivider,
    shadow: Glass.darkShadow,
    backlight: Glass.darkBacklight,
  );

  static const GlassColors light = GlassColors(
    fill: Glass.lightFill,
    lens: Glass.lightLens,
    edgeHigh: Glass.lightEdgeHigh,
    edgeLow: Glass.lightEdgeLow,
    divider: Glass.lightDivider,
    shadow: Glass.lightShadow,
    backlight: Glass.lightBacklight,
  );

  final Color fill;
  final Color lens;
  final Color edgeHigh;
  final Color edgeLow;
  final Color divider;
  final Color shadow;

  /// Strongest accent alpha of the backlight in candidate B.
  final double backlight;
}

/// Floating frosted-glass panel: a soft drop shadow outside, then one
/// [BackdropFilter] that blurs the content behind, a translucent fill and a
/// hairline edge that is bright at the top and fades toward the bottom.
class GlassBar extends StatelessWidget {
  const GlassBar({
    required this.radius,
    required this.colors,
    required this.child,
    super.key,
  });

  final double radius;
  final GlassColors colors;
  final Widget child;

  static final ImageFilter _blur = ImageFilter.blur(
    sigmaX: Glass.blur,
    sigmaY: Glass.blur,
  );

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _GlassShadowPainter(
                radius: radius,
                color: colors.shadow,
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: shape,
          child: BackdropFilter(
            filter: _blur,
            child: CustomPaint(
              foregroundPainter: _GlassEdgePainter(
                radius: radius,
                high: colors.edgeHigh,
                low: colors.edgeLow,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(color: colors.fill),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Drop shadow around the bar only, never under it, so it does not darken
/// the translucent glass.
class _GlassShadowPainter extends CustomPainter {
  _GlassShadowPainter({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rrect.outerRect.inflate(Glass.shadowBlur * 4))
      ..addRRect(rrect);
    canvas
      ..save()
      ..clipPath(outside)
      ..drawRRect(
        rrect.shift(const Offset(0, Glass.shadowOffset)),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            Glass.shadowBlur,
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GlassShadowPainter old) =>
      old.radius != radius || old.color != color;
}

/// The bar's hairline edge: light catching the top of the glass.
class _GlassEdgePainter extends CustomPainter {
  _GlassEdgePainter({
    required this.radius,
    required this.high,
    required this.low,
  });

  final double radius;
  final Color high;
  final Color low;

  final Paint _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = Sizes.hairline;
  Size? _shaderSize;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (_shaderSize != size) {
      _shaderSize = size;
      _edge.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [high, low],
      ).createShader(rect);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(Sizes.hairline / 2),
        Radius.circular(radius),
      ),
      _edge,
    );
  }

  @override
  bool shouldRepaint(_GlassEdgePainter old) =>
      old.radius != radius || old.high != high || old.low != low;
}

/// Live values of the navigation spring, read by the indicator painters on
/// every frame without rebuilding widgets.
class NavMotion extends ChangeNotifier {
  NavMotion({required this.position, required this.fade}) {
    position.addListener(notifyListeners);
    fade.addListener(notifyListeners);
  }

  /// Highlight centre in item units: 0 is the centre of the first item.
  final AnimationController position;

  /// Opacity of the indicator: 1, or rising from 0 after a jump with
  /// reduced motion.
  final Animation<double> fade;

  /// Speed of the highlight centre, in items per second.
  double get velocity => position.isAnimating ? position.velocity : 0;

  /// Speed as a fraction of full stretch, from 0 (still) to 1.
  double get speed =>
      math.min(1, velocity.abs() / Motion.pillStretchVelocity).toDouble();

  @override
  void dispose() {
    position.removeListener(notifyListeners);
    fade.removeListener(notifyListeners);
    super.dispose();
  }
}

/// Paints the selected-tab indicator of a glass navigation bar, in the
/// bar's own coordinates, following [motion] on every frame.
abstract class NavIndicatorPainter extends CustomPainter {
  NavIndicatorPainter({
    required this.motion,
    required this.itemCount,
    required this.direction,
    required this.accent,
    required this.colors,
  }) : super(repaint: motion);

  /// The painter for [style], which must be a glass style.
  factory NavIndicatorPainter.of(
    NavHighlightStyle style, {
    required NavMotion motion,
    required int itemCount,
    required TextDirection direction,
    required Color accent,
    required GlassColors colors,
  }) => switch (style) {
    NavHighlightStyle.glass => GlassLensPainter(
      motion: motion,
      itemCount: itemCount,
      direction: direction,
      accent: accent,
      colors: colors,
    ),
    NavHighlightStyle.backlit => BacklightPainter(
      motion: motion,
      itemCount: itemCount,
      direction: direction,
      accent: accent,
      colors: colors,
    ),
    NavHighlightStyle.dot => EisnDotPainter(
      motion: motion,
      itemCount: itemCount,
      direction: direction,
      accent: accent,
      colors: colors,
    ),
    NavHighlightStyle.dotMatrix => throw ArgumentError.value(
      style,
      'style',
      'not a glass style',
    ),
  };

  final NavMotion motion;
  final int itemCount;
  final TextDirection direction;
  final Color accent;
  final GlassColors colors;

  /// Size of the indicator at rest in a bar of [size].
  Size restSize(Size size);

  /// Corner radius of the keyboard focus ring around the resting
  /// indicator.
  double get ringRadius;

  /// The indicator's main shape right now, in bar coordinates.
  Rect indicatorRect(Size size);

  /// Current opacity, from [NavMotion.fade].
  double get opacity => motion.fade.value;

  double itemWidth(Size size) => size.width / itemCount;

  /// Centre of the highlight right now, from the left edge of the bar.
  double centreX(Size size) {
    final fromStart = (motion.position.value + 0.5) * itemWidth(size);
    return direction == TextDirection.rtl ? size.width - fromStart : fromStart;
  }

  /// -1 when moving toward the left edge, 1 toward the right, 0 when still.
  double get leading {
    final sign = motion.velocity.sign;
    return direction == TextDirection.rtl ? -sign : sign;
  }

  /// A rest-[width] span centred on [centre], widened by [extra] on the
  /// leading side and kept within [min] and [max].
  (double, double) stretchedSpan(
    double centre,
    double width,
    double extra, {
    required double min,
    required double max,
  }) {
    final left = centre - width / 2 - (leading < 0 ? extra : 0);
    final right = centre + width / 2 + (leading > 0 ? extra : 0);
    return (left.clamp(min, max), right.clamp(min, max));
  }

  @override
  bool shouldRepaint(NavIndicatorPainter oldDelegate) =>
      oldDelegate.runtimeType != runtimeType ||
      oldDelegate.motion != motion ||
      oldDelegate.itemCount != itemCount ||
      oldDelegate.direction != direction ||
      oldDelegate.accent != accent ||
      oldDelegate.colors != colors;
}

/// A: a clearer, brighter glass lens behind the selected icon. It
/// stretches toward where it is going and flattens a little, so it keeps
/// its volume, then settles round.
class GlassLensPainter extends NavIndicatorPainter {
  GlassLensPainter({
    required super.motion,
    required super.itemCount,
    required super.direction,
    required super.accent,
    required super.colors,
  });

  final Paint _fill = Paint();
  final Paint _shadow = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, Space.xs);
  final Paint _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = Sizes.hairline;
  Size? _shaderSize;

  @override
  Size restSize(Size size) =>
      Size(itemWidth(size) - 2 * Space.xs, size.height - 2 * Space.xs);

  @override
  double get ringRadius => Radii.pill;

  @override
  Rect indicatorRect(Size size) {
    final rest = restSize(size);
    final speed = motion.speed;
    final height = rest.height * (1 - Motion.lensSquash * speed);
    final (left, right) = stretchedSpan(
      centreX(size),
      rest.width,
      rest.width * Motion.pillStretch * speed,
      min: Space.xxs,
      max: size.width - Space.xxs,
    );
    final top = (size.height - height) / 2;
    return Rect.fromLTRB(left, top, right, top + height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = opacity;
    if (alpha <= 0) return;
    if (_shaderSize != size) {
      _shaderSize = size;
      _edge.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [colors.edgeHigh, colors.edgeLow],
      ).createShader(Offset.zero & size);
    }
    final rect = indicatorRect(size);
    final lens = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.shortestSide / 2),
    );

    _shadow.color = colors.shadow.withValues(alpha: colors.shadow.a * alpha);
    canvas.drawRRect(lens.shift(const Offset(0, Space.xxs / 2)), _shadow);
    _fill.color = colors.lens.withValues(alpha: colors.lens.a * alpha);
    canvas.drawRRect(lens, _fill);
    _edge.color = Color.fromRGBO(0, 0, 0, alpha);
    canvas.drawRRect(lens.deflate(Sizes.hairline / 2), _edge);
  }
}

/// B: hairline dividers cut the bar into segments. The selected segment is
/// lit from its bottom edge: an accent strip with a glow that fades upward
/// before it reaches the icon. The glow widens with speed and tints the
/// dividers it passes, so light spills into the neighbours while it moves.
class BacklightPainter extends NavIndicatorPainter {
  BacklightPainter({
    required super.motion,
    required super.itemCount,
    required super.direction,
    required super.accent,
    required super.colors,
  }) : _glow = Paint()
         ..shader = RadialGradient(
           colors: [
             for (final stop in glowStops)
               accent.withValues(alpha: colors.backlight * stop.alpha),
           ],
           stops: [for (final stop in glowStops) stop.at],
         ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

  /// The glow's fall-off: alpha, as a fraction of [GlassColors.backlight],
  /// at a distance from the strip, as a fraction of its reach.
  static const List<({double at, double alpha})> glowStops = [
    (at: 0, alpha: 1),
    (at: 0.45, alpha: 0.3),
    (at: 1, alpha: 0),
  ];

  /// Alpha of the glow at [distance] (a fraction of its reach) straight
  /// above the strip, for a peak alpha of [peak].
  static double glowAlphaAt(double distance, double peak) {
    for (var i = 1; i < glowStops.length; i++) {
      final a = glowStops[i - 1];
      final b = glowStops[i];
      if (distance <= b.at) {
        final t = (distance - a.at) / (b.at - a.at);
        return peak * (a.alpha + (b.alpha - a.alpha) * t.clamp(0.0, 1.0));
      }
    }
    return 0;
  }

  final Paint _glow;
  final Paint _strip = Paint();
  final Paint _divider = Paint()..strokeWidth = Sizes.hairline;

  /// Height of the glow above the bottom edge, as a fraction of the bar:
  /// it fades out at the icon's centre.
  static const double glowReach = 0.5;

  /// Width of the strip at rest, as a fraction of the item.
  static const double stripWidth = 0.5;

  @override
  Size restSize(Size size) =>
      Size(itemWidth(size) - 2 * Space.xs, size.height - 2 * Space.xs);

  @override
  double get ringRadius => Radii.m;

  /// The light strip along the bottom edge.
  @override
  Rect indicatorRect(Size size) {
    final width = itemWidth(size) * stripWidth;
    final (left, right) = stretchedSpan(
      centreX(size),
      width,
      width * Motion.pillStretch * motion.speed,
      // Clear of the bar's rounded corners.
      min: Space.m,
      max: size.width - Space.m,
    );
    final bottom = size.height - Space.xxs;
    return Rect.fromLTRB(
      left,
      bottom - Sizes.navigationLightStrip,
      right,
      bottom,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = opacity;
    final item = itemWidth(size);
    final centre = centreX(size);
    final speed = motion.speed;

    // Dividers between segments, catching the light nearby.
    for (var k = 1; k < itemCount; k++) {
      final x = k * item;
      final near = (1 - (x - centre).abs() / item).clamp(0.0, 1.0) * alpha;
      _divider.color = Color.lerp(
        colors.divider,
        accent.withValues(alpha: colors.backlight),
        near * near,
      )!;
      canvas.drawLine(
        Offset(x, Space.m),
        Offset(x, size.height - Space.m),
        _divider,
      );
    }
    if (alpha <= 0) return;

    final strip = indicatorRect(size);
    _glow.color = Color.fromRGBO(0, 0, 0, alpha);
    canvas
      ..save()
      ..translate(strip.center.dx, size.height)
      ..scale(item * (0.8 + 0.5 * speed), size.height * glowReach)
      ..drawCircle(Offset.zero, 1, _glow)
      ..restore();

    _strip.color = accent.withValues(alpha: accent.a * alpha);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        strip,
        const Radius.circular(Sizes.navigationLightStrip / 2),
      ),
      _strip,
    );
  }
}

/// C: the accent dot of the eisn. wordmark under the selected icon. Moving,
/// it draws out into a drop with its tail behind, then settles round.
class EisnDotPainter extends NavIndicatorPainter {
  EisnDotPainter({
    required super.motion,
    required super.itemCount,
    required super.direction,
    required super.accent,
    required super.colors,
  });

  final Paint _dot = Paint();

  /// Centre of the dot below the bar's middle line.
  static const double drop =
      Sizes.navigationIcon / 2 + Space.xs + Sizes.navigationDot / 2;

  @override
  Size restSize(Size size) =>
      const Size.square(Sizes.navigationIcon + 2 * Space.s);

  @override
  double get ringRadius => Radii.pill;

  @override
  Rect indicatorRect(Size size) {
    const d = Sizes.navigationDot;
    final speed = motion.speed;
    final length = d + itemWidth(size) * Motion.dotStretch * speed;
    final height = d * (1 - Motion.dotSquash * speed);
    final head = centreX(size) + leading * d / 2;
    final y = size.height / 2 + drop;
    // The tail trails behind the head, against the direction of travel.
    final left = leading > 0 ? head - length : head - (leading < 0 ? 0 : d / 2);
    final right = leading < 0 ? head + length : left + length;
    return Rect.fromLTRB(left, y - height / 2, right, y + height / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = opacity;
    if (alpha <= 0) return;
    final rect = indicatorRect(size);
    _dot.color = accent.withValues(alpha: accent.a * alpha);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)),
      _dot,
    );
  }
}
