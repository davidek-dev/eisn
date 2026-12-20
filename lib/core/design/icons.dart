import 'package:material_ui/material_ui.dart';

import 'icon_paths.dart';
import 'tokens.dart';

/// How an [EisnIconData] is drawn.
enum EisnIconStyle {
  /// Closed outlines, filled (Phosphor glyphs).
  fill,

  /// Centre lines, stroked with round caps and joins (Hugeicons).
  stroke,
}

/// A vector icon drawn by [EisnIcon]: path commands in a 24 x 24 space.
///
/// The paths come from `icon_paths.dart`, which
/// `tool/icons/generate_icons.py` generates from the upstream sources, so
/// the app needs no icon font or SVG package.
@immutable
class EisnIconData {
  const EisnIconData(
    this.name,
    this.paths, {
    required this.style,
    this.strokeWidth = 1,
    this.scale = 1,
    this.matchTextDirection = false,
  });

  /// Identifies the icon in tests and debug output.
  final String name;

  /// Path commands, see `icon_paths.dart`.
  final List<String> paths;
  final EisnIconStyle style;

  /// Stroke width in the 24-unit space, for [EisnIconStyle.stroke].
  final double strokeWidth;

  /// Optical size correction around the centre, so icons from both sets
  /// look the same size.
  final double scale;

  /// Mirrors the icon in right-to-left layouts.
  final bool matchTextDirection;

  @override
  String toString() => 'EisnIconData($name)';
}

/// The app's own icon set.
///
/// Phosphor Light (MIT, Phosphor Icons) and Hugeicons stroke rounded (MIT,
/// Halal Labs), picked per section by the owner. Hugeicons are drawn at a
/// stroke of 1.0 instead of their default 1.5, to match the thin Phosphor
/// Light lines (about 1.1 units at 24). The account entry uses the
/// Material Symbols `person` icon at weight 200, optical size 40
/// (Apache-2.0, Google).
abstract final class EisnIcons {
  /// Hugeicons `calendar-03`.
  static const EisnIconData plan = EisnIconData(
    'plan',
    IconPaths.plan,
    style: EisnIconStyle.stroke,
    // The closed frame reads larger than the open figures.
    scale: 0.96,
  );

  /// Phosphor Light `person-simple-run`. Points the way of reading, so it
  /// mirrors in right-to-left layouts.
  static const EisnIconData run = EisnIconData(
    'run',
    IconPaths.run,
    style: EisnIconStyle.fill,
    matchTextDirection: true,
  );

  /// Hugeicons `body-part-muscle`.
  static const EisnIconData strength = EisnIconData(
    'strength',
    IconPaths.strength,
    style: EisnIconStyle.stroke,
  );

  /// Phosphor Light `moon`.
  static const EisnIconData sleep = EisnIconData(
    'sleep',
    IconPaths.sleep,
    style: EisnIconStyle.fill,
  );

  /// Phosphor Light `person-simple`.
  static const EisnIconData body = EisnIconData(
    'body',
    IconPaths.body,
    style: EisnIconStyle.fill,
  );

  /// Material Symbols Outlined `person`, weight 200, optical size 40. The
  /// owner's avatar: the entry to settings.
  static const EisnIconData account = EisnIconData(
    'account',
    IconPaths.person,
    style: EisnIconStyle.fill,
    // The figure sits inside a wide margin of its 40 px grid.
    scale: 1.25,
  );
}

/// Draws an [EisnIconData] at [size] in [color].
///
/// Decorative: the surrounding control carries the label.
class EisnIcon extends StatelessWidget {
  const EisnIcon(
    this.icon, {
    required this.color,
    this.size = Sizes.icon,
    super.key,
  });

  final EisnIconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mirror =
        icon.matchTextDirection &&
        Directionality.maybeOf(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: EisnIconPainter(icon: icon, color: color, mirror: mirror),
        ),
      ),
    );
  }
}

/// Paints an [EisnIconData] into its box. Paths are parsed once per icon
/// and cached; painting allocates nothing but the painter's own [Paint].
class EisnIconPainter extends CustomPainter {
  EisnIconPainter({
    required this.icon,
    required this.color,
    this.mirror = false,
  });

  final EisnIconData icon;
  final Color color;
  final bool mirror;

  static const double _box = 24;

  static final Map<EisnIconData, List<Path>> _cache = {};

  late final Paint _paint = Paint()
    ..isAntiAlias = true
    ..style = icon.style == EisnIconStyle.stroke
        ? PaintingStyle.stroke
        : PaintingStyle.fill
    ..strokeWidth = icon.strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  List<Path> get _paths =>
      _cache.putIfAbsent(icon, () => [for (final p in icon.paths) parse(p)]);

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / _box * icon.scale;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(mirror ? -unit : unit, unit)
      ..translate(-_box / 2, -_box / 2);
    _paint.color = color;
    for (final path in _paths) {
      canvas.drawPath(path, _paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(EisnIconPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.color != color ||
      oldDelegate.mirror != mirror;

  /// Parses the commands that `tool/icons/generate_icons.py` writes:
  /// absolute M, L, Q, C and Z, numbers separated by spaces.
  @visibleForTesting
  static Path parse(String commands) {
    final path = Path();
    final tokens = RegExp(
      r'[MLQCZ]|-?[0-9]*\.?[0-9]+',
    ).allMatches(commands).map((m) => m.group(0)!).toList();
    var i = 0;
    double next() => double.parse(tokens[i++]);
    while (i < tokens.length) {
      switch (tokens[i++]) {
        case 'M':
          path.moveTo(next(), next());
        case 'L':
          path.lineTo(next(), next());
        case 'Q':
          path.quadraticBezierTo(next(), next(), next(), next());
        case 'C':
          path.cubicTo(next(), next(), next(), next(), next(), next());
        case 'Z':
          path.close();
        case final t:
          throw FormatException('Unexpected icon path token', t);
      }
    }
    return path;
  }
}
