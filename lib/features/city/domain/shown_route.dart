import 'dart:math' as math;
import 'dart:typed_data';

import 'city_map.dart';

/// The part of a run that may be shown to others, in metres around
/// [ground]: everything near the start and the finish is left out, because
/// most runs start at home.
///
/// The hidden circles are not centred on the real points, and the shift is
/// the same for every run from the same place, so many shared pictures do
/// not give it away either. Location data: never log it.
final class ShownRoute {
  const ShownRoute(this.ground, this.pieces, this.reach);

  factory ShownRoute.of(List<Place> route) {
    if (route.length < 2) {
      final at = route.isEmpty ? (lat: 0.0, lon: 0.0) : route.first;
      return ShownRoute(Ground(at), const [], hiddenMeters);
    }
    final rough = Ground(route.first);
    final all = [for (final p in route) rough.meters(p)];
    var length = 0.0;
    for (var i = 1; i < all.length; i++) {
      length += _far(all[i], all[i - 1]);
    }
    // Short runs would vanish completely.
    final hidden = math.min(hiddenMeters, length * 0.1);
    final start = _shifted(route.first, all.first, hidden);
    final end = _shifted(route.last, all.last, hidden);
    bool open((double, double) p) =>
        _far(p, start) > hidden && _far(p, end) > hidden;

    final kept = [for (final p in all) if (open(p)) p];
    // The middle of what is shown, never the middle of the whole run.
    final (cx, cy) = kept.isEmpty ? all[all.length ~/ 2] : _middle(kept);
    var reach = 0.0;
    for (final p in kept) {
      reach = math.max(reach, _far(p, (cx, cy)));
    }
    final pieces = <Float32List>[];
    var piece = <double>[];
    void end_() {
      if (piece.length > 3) pieces.add(Float32List.fromList(piece));
      piece = [];
    }

    for (final p in all) {
      if (!open(p)) {
        end_();
        continue;
      }
      final (x, y) = (p.$1 - cx, p.$2 - cy);
      final n = piece.length;
      // Fixes closer than 4 m only make the line restless.
      if (n > 1 && _far((x, y), (piece[n - 2], piece[n - 1])) < 4) continue;
      piece
        ..add(x)
        ..add(y);
    }
    end_();
    return ShownRoute(
      Ground(rough.placeAt(cx, cy)),
      [for (final p in pieces) _smooth(p)],
      reach,
    );
  }

  static const hiddenMeters = 200.0;

  final Ground ground;
  final List<Float32List> pieces;

  /// Metres from the centre to the farthest shown point.
  final double reach;

  static double _far((double, double) a, (double, double) b) =>
      math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));

  static (double, double) _middle(List<(double, double)> points) {
    var x0 = double.infinity, x1 = -x0, y0 = x0, y1 = -x0;
    for (final (x, y) in points) {
      x0 = math.min(x0, x);
      x1 = math.max(x1, x);
      y0 = math.min(y0, y);
      y1 = math.max(y1, y);
    }
    return ((x0 + x1) / 2, (y0 + y1) / 2);
  }

  /// Moves [at] by up to 60 % of [hidden], always the same way for places
  /// in the same block of about 300 m.
  static (double, double) _shifted(
    Place place,
    (double, double) at,
    double hidden,
  ) {
    final seed =
        (place.lat * 370).floor() * 73856093 ^
        (place.lon * 220).floor() * 19349663;
    final random = math.Random(seed & 0x7fffffff);
    final angle = random.nextDouble() * 2 * math.pi;
    final far = hidden * (0.25 + 0.35 * random.nextDouble());
    return (at.$1 + math.cos(angle) * far, at.$2 + math.sin(angle) * far);
  }

  /// GPS lines jump a little from side to side.
  static Float32List _smooth(Float32List line) {
    var from = line;
    for (var pass = 0; pass < 2; pass++) {
      final out = Float32List.fromList(from);
      for (var i = 2; i + 3 < from.length; i++) {
        out[i] = (from[i - 2] + 2 * from[i] + from[i + 2]) / 4;
      }
      from = out;
    }
    return from;
  }
}
