import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'tokens.dart';

/// The [Glass] colours of one brightness.
@immutable
class GlassColors {
  const GlassColors({
    required this.fill,
    required this.lens,
    required this.edgeHigh,
    required this.edgeLow,
    required this.shadow,
    required this.rimHigh,
    required this.rimLow,
  });

  factory GlassColors.of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static const GlassColors dark = GlassColors(
    fill: Glass.darkFill,
    lens: Glass.darkLens,
    edgeHigh: Glass.darkEdgeHigh,
    edgeLow: Glass.darkEdgeLow,
    shadow: Glass.darkShadow,
    rimHigh: Glass.darkRimHigh,
    rimLow: Glass.darkRimLow,
  );

  static const GlassColors light = GlassColors(
    fill: Glass.lightFill,
    lens: Glass.lightLens,
    edgeHigh: Glass.lightEdgeHigh,
    edgeLow: Glass.lightEdgeLow,
    shadow: Glass.lightShadow,
    rimHigh: Glass.lightRimHigh,
    rimLow: Glass.lightRimLow,
  );

  final Color fill;
  final Color lens;
  final Color edgeHigh;
  final Color edgeLow;
  final Color shadow;

  /// Light along the inside of the lens's top edge.
  final Color rimHigh;

  /// Shade along the inside of the lens's bottom edge.
  final Color rimLow;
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

/// Live values of the navigation spring, read by [GlassLensPainter] on
/// every frame without rebuilding widgets.
class NavMotion extends ChangeNotifier {
  NavMotion({required this.position, required this.fade}) {
    position.addListener(notifyListeners);
    fade.addListener(notifyListeners);
  }

  /// Highlight centre in item units: 0 is the centre of the first item.
  final AnimationController position;

  /// Opacity of the lens: 1, or rising from 0 after a jump with reduced
  /// motion.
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

/// The selected-tab lens of the glass navigation bar: a clearer, brighter
/// piece of glass behind the selected icon, painted in the bar's own
/// coordinates and following [motion] on every frame.
///
/// The lens has no outline. A wide soft shadow lifts it off the bar, and
/// a feathered rim inside it, lit at the top and shaded at the bottom,
/// gives it a rounded glass edge.
///
/// While it moves it stretches toward where it is going and flattens a
/// little, so it keeps its volume, then settles round.
class GlassLensPainter extends CustomPainter {
  GlassLensPainter({
    required this.motion,
    required this.itemCount,
    required this.direction,
    required this.accent,
    required this.colors,
  }) : super(repaint: motion);

  final NavMotion motion;
  final int itemCount;
  final TextDirection direction;

  /// Colour of the selected icon, which the lens has to keep legible.
  final Color accent;
  final GlassColors colors;

  final Paint _fill = Paint();
  final Paint _shadow = Paint()
    ..maskFilter = const MaskFilter.blur(
      BlurStyle.normal,
      Glass.lensShadowBlur,
    );
  final Paint _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = Glass.rimWidth
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, Glass.rimBlur);
  Size? _shaderSize;

  /// Size of the lens at rest in a bar of [size].
  Size restSize(Size size) =>
      Size(itemWidth(size) - 2 * Space.xs, size.height - 2 * Space.xs);

  /// Corner radius of the keyboard focus ring around the resting lens.
  double get ringRadius => Radii.pill;

  /// Current opacity, from [NavMotion.fade].
  double get opacity => motion.fade.value;

  double itemWidth(Size size) => size.width / itemCount;

  /// Centre of the lens right now, from the left edge of the bar.
  double centreX(Size size) {
    final fromStart = (motion.position.value + 0.5) * itemWidth(size);
    return direction == TextDirection.rtl ? size.width - fromStart : fromStart;
  }

  /// -1 when moving toward the left edge, 1 toward the right, 0 when still.
  double get leading {
    final sign = motion.velocity.sign;
    return direction == TextDirection.rtl ? -sign : sign;
  }

  /// The lens right now, in bar coordinates: the rest size, widened on the
  /// leading side and flattened with speed, and kept inside the bar.
  Rect indicatorRect(Size size) {
    final rest = restSize(size);
    final speed = motion.speed;
    final height = rest.height * (1 - Motion.lensSquash * speed);
    final extra = rest.width * Motion.pillStretch * speed;
    final centre = centreX(size);
    final left = centre - rest.width / 2 - (leading < 0 ? extra : 0);
    final right = centre + rest.width / 2 + (leading > 0 ? extra : 0);
    const min = Space.xxs;
    final max = size.width - Space.xxs;
    final top = (size.height - height) / 2;
    return Rect.fromLTRB(
      left.clamp(min, max),
      top,
      right.clamp(min, max),
      top + height,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = opacity;
    if (alpha <= 0) return;
    if (_shaderSize != size) {
      _shaderSize = size;
      // The lens only moves sideways, so one vertical gradient over its
      // resting height serves every frame.
      final rest = restSize(size);
      final top = (size.height - rest.height) / 2;
      _rim.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          colors.rimHigh,
          colors.rimHigh.withValues(alpha: 0),
          colors.rimLow.withValues(alpha: 0),
          colors.rimLow,
        ],
        stops: const [0, Glass.rimLightEnd, Glass.rimShadeStart, 1],
      ).createShader(Rect.fromLTWH(0, top, size.width, rest.height));
    }
    final rect = indicatorRect(size);
    final lens = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.shortestSide / 2),
    );

    _shadow.color = colors.shadow.withValues(alpha: colors.shadow.a * alpha);
    canvas.drawRRect(
      lens.shift(const Offset(0, Glass.lensShadowOffset)),
      _shadow,
    );
    _fill.color = colors.lens.withValues(alpha: colors.lens.a * alpha);
    canvas.drawRRect(lens, _fill);
    // The shader carries the rim colours; the paint colour only fades it.
    _rim.color = Color.fromRGBO(0, 0, 0, alpha);
    canvas
      ..save()
      ..clipRRect(lens)
      ..drawRRect(lens, _rim)
      ..restore();
  }

  @override
  bool shouldRepaint(GlassLensPainter oldDelegate) =>
      oldDelegate.motion != motion ||
      oldDelegate.itemCount != itemCount ||
      oldDelegate.direction != direction ||
      oldDelegate.accent != accent ||
      oldDelegate.colors != colors;
}
