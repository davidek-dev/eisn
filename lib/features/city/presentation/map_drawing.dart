import 'dart:typed_data';
import 'dart:ui';

import '../domain/city_map.dart';

/// The map as a quiet dark picture behind a route. Made once per map and
/// drawn at any size.
final class MapDrawing {
  MapDrawing(CityMap map, this.ground) {
    for (final g in map.greens) {
      _add(_greens, g.rings);
    }
    for (final w in map.waters) {
      _add(_waters, w);
    }
    for (final r in map.roads) {
      final path = r.width >= 7.5
          ? _large
          : r.width >= 4
          ? _small
          : _paths;
      _line(path, r.line);
    }
  }

  final Ground ground;
  final Path _greens = Path()..fillType = PathFillType.evenOdd;
  final Path _waters = Path()..fillType = PathFillType.evenOdd;
  final Path _large = Path();
  final Path _small = Path();
  final Path _paths = Path();

  static void _add(Path to, List<Float32List> rings) {
    for (final r in rings) {
      _line(to, r);
      to.close();
    }
  }

  static void _line(Path to, Float32List p) {
    if (p.length < 4) return;
    to.moveTo(p[0], p[1]);
    for (var i = 2; i + 1 < p.length; i += 2) {
      to.lineTo(p[i], p[i + 1]);
    }
  }

  /// Draws the map with its centre at [middle] and [scale] pixels per
  /// metre.
  void paint(Canvas canvas, Offset middle, double scale) {
    canvas
      ..save()
      ..translate(middle.dx, middle.dy)
      ..scale(scale);
    Paint fill(int color) => Paint()..color = Color(color);
    Paint line(int color, double pixels, double meters) => Paint()
      ..color = Color(color)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = (pixels / scale).clamp(meters * 0.6, meters * 6);
    canvas
      ..drawPath(_greens, fill(0xFF13211E))
      ..drawPath(_waters, fill(0xFF17282E))
      ..drawPath(_paths, line(0xFF17171A, 1.2, 3))
      ..drawPath(_small, line(0xFF1F1F23, 2.4, 6))
      ..drawPath(_large, line(0xFF2A2A2F, 4.5, 9))
      ..restore();
  }
}
