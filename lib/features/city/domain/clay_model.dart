import 'dart:math' as math;
import 'dart:typed_data';

import 'city_map.dart';

/// What a cell of the clay city is made of. The order is the order of the
/// colours in [ClayLook].
abstract final class Clay {
  static const ground = 0, road = 1, green = 2, water = 3, building = 4;
  static const tree = 5, route = 6, outside = 7;

  /// Balls around the city: quiet ones, the routine, and the numbers.
  static const quiet = 8, routine = 9, digit = 10;
}

/// Cut of the model: a round plate, or a square one to look at from close.
enum ClayPlate { disc, slab }

/// A city as a height map: one height and one material per cell. Ported
/// from `tool/reference/clay_city/model2.py`.
final class ClayModel {
  ClayModel._(this.size, this.perMeter)
    : z = Float32List(size * size),
      material = Uint8List(size * size),
      way = Uint8List(size * size);

  /// Builds the plate. It shows [reach] metres from the middle, which lies
  /// [offset] metres from the centre of the map. [route] pieces are in
  /// metres like the map. [quarter] turns everything by quarter turns.
  factory ClayModel.build(
    CityMap map,
    List<Float32List> route, {
    required ClayPlate plate,
    required double reach,
    (double, double) offset = (0, 0),
    int quarter = 0,
  }) {
    final m = ClayModel._(2 * (radius + pad), radius / reach);
    m._make(map, route, plate, offset, quarter);
    return m;
  }

  /// Half the plate and the empty rim around it, in cells.
  static const radius = 1000, pad = 120;

  /// Where the ground beside the plate lies.
  static const floor = -85.0;

  final int size;

  /// Cells per metre.
  final double perMeter;
  final Float32List z;
  final Uint8List material;

  /// For route cells how far along the run they are, 1 to 255.
  final Uint8List way;

  void _make(
    CityMap map,
    List<Float32List> route,
    ClayPlate plate,
    (double, double) offset,
    int quarter,
  ) {
    final n = size, cells = n * n, s = perMeter;
    Float32List place(Float32List points) {
      final out = Float32List(points.length);
      for (var i = 0; i + 1 < points.length; i += 2) {
        final x = (points[i] - offset.$1) * s;
        final y = (points[i + 1] - offset.$2) * s;
        final (u, v) = switch (quarter % 4) {
          0 => (x, y),
          1 => (-y, x),
          2 => (-x, -y),
          _ => (y, -x),
        };
        out[i] = u + n / 2;
        out[i + 1] = v + n / 2;
      }
      return out;
    }

    // How far inside the plate a cell is.
    final edge = Float32List(cells);
    for (var y = 0, i = 0; y < n; y++) {
      for (var x = 0; x < n; x++, i++) {
        edge[i] = _inside(plate, x + 0.5 - n / 2, y + 0.5 - n / 2);
      }
    }

    // Flat things: 1 park, 2 wood, 4 water, 8 road.
    final flat = Uint8List(cells);
    for (final g in map.greens) {
      final bit = g.wooded ? 2 : 1;
      _fill([for (final r in g.rings) place(r)], (from, to) {
        for (var i = from; i < to; i++) {
          flat[i] |= bit;
        }
      });
    }
    for (final w in map.waters) {
      _fill([for (final r in w) place(r)], (from, to) {
        for (var i = from; i < to; i++) {
          flat[i] |= 4;
        }
      });
    }
    for (final r in map.roads) {
      _stroke(
        place(r.line),
        math.max(1.6, r.width * s * 0.55),
        (i, _, _) => flat[i] |= 8,
      );
    }
    for (var i = 0; i < cells; i++) {
      final f = flat[i];
      final (height, kind) = f & 8 != 0
          ? (0.0, Clay.road)
          : f & 4 != 0
          ? (-7.0, Clay.water)
          : f & 3 != 0
          ? (1.6, Clay.green)
          : (0.8, Clay.ground);
      z[i] = height;
      material[i] = kind;
    }

    _build(map, place, edge);
    _plant(flat, edge);
    _lay([for (final r in route) place(r)]);

    // Round the rim of the plate and drop the rest to the floor.
    const rim = 9.0;
    for (var i = 0; i < cells; i++) {
      if (edge[i] <= 0) {
        z[i] = floor;
        material[i] = Clay.outside;
        way[i] = 0;
      } else if (edge[i] < rim) {
        final w = rim - edge[i];
        z[i] -= rim - math.sqrt(rim * rim - w * w);
      }
    }
  }

  static double _inside(ClayPlate plate, double x, double y) {
    if (plate == ClayPlate.disc) return radius - math.sqrt(x * x + y * y);
    // A square with round corners.
    const corner = 60.0;
    final qx = x.abs() - radius + corner, qy = y.abs() - radius + corner;
    final ox = math.max(qx, 0.0), oy = math.max(qy, 0.0);
    return corner - math.sqrt(ox * ox + oy * oy) - math.min(math.max(qx, qy), 0);
  }

  void _build(
    CityMap map,
    Float32List Function(Float32List) place,
    Float32List edge,
  ) {
    final n = size, s = perMeter;
    // Seen from high above, true heights would look flat.
    final up = 1.12 * s * math.sqrt(math.max(1, 1.6 / s));
    final tall = Float32List(n * n);
    for (final b in map.buildings) {
      final rings = [for (final r in b.rings) place(r)];
      var count = 0;
      _fill(rings, (from, to) => count += to - from);
      final area = count / s / s;
      if (count < 6 || area < 12) continue;
      final random = _noise(rings.first[0].floor(), rings.first[1].floor());
      final meters =
          b.height ?? (area > 260 ? 17 + random * 9 : 5 + random * 4);
      final h = meters.clamp(4.0, 72.0) * up;
      _fill(rings, (from, to) {
        for (var i = from; i < to; i++) {
          if (tall[i] < h) tall[i] = h;
        }
      });
    }
    // Soft edges, as if pressed from clay.
    final d = _distance((i) => tall[i] > 0);
    for (var i = 0; i < tall.length; i++) {
      final h = tall[i];
      if (h <= 0) continue;
      final r = math.min(5.0, h * 0.4);
      final e = (r - d[i]).clamp(0.0, r);
      z[i] = h - (r - math.sqrt(math.max(0, r * r - e * e)));
      material[i] = Clay.building;
    }
  }

  void _plant(Uint8List flat, Float32List edge) {
    final n = size;
    final free = _distance(
      (i) => material[i] == Clay.green && edge[i] > 14,
    );
    final scale = perMeter.clamp(0.8, 2.0) / 2;
    final step = (21 * scale).round();
    for (var gy = 1; gy * step < n - 24; gy++) {
      for (var gx = 1; gx * step < n - 24; gx++) {
        final a = _noise(gx, gy), b = _noise(gy + 977, gx);
        final x = (gx * step + (a - 0.5) * step * 0.7).round();
        final y = (gy * step + (b - 0.5) * step * 0.7).round();
        final i = y * n + x;
        if (free[i] < 6 * scale) continue;
        if (_noise(gx + 5000, gy) > (flat[i] & 2 != 0 ? 0.92 : 0.55)) continue;
        final r = (6 + _noise(gx, gy + 5000) * 4.5) * scale;
        final reach = r.ceil();
        for (var dy = -reach; dy <= reach; dy++) {
          for (var dx = -reach; dx <= reach; dx++) {
            final q = r * r - dx * dx - dy * dy;
            if (q <= 0) continue;
            final at = i + dy * n + dx;
            final h = 5 * scale + r + math.sqrt(q);
            if (h > z[at]) {
              z[at] = h;
              material[at] = Clay.tree;
            }
          }
        }
      }
    }
  }

  /// The run as a round cord on the ground.
  void _lay(List<Float32List> pieces) {
    const r = 13.0;
    var total = 0.0;
    final lengths = [
      for (final p in pieces)
        () {
          var length = 0.0;
          for (var i = 2; i + 1 < p.length; i += 2) {
            length += math.sqrt(
              math.pow(p[i] - p[i - 2], 2) + math.pow(p[i + 1] - p[i - 1], 2),
            );
          }
          total += length;
          return length;
        }(),
    ];
    if (total <= 0) return;
    // Trees would hide it.
    for (final p in pieces) {
      _stroke(p, r + 9, (i, _, _) {
        if (material[i] == Clay.tree) {
          z[i] = 1;
          material[i] = Clay.green;
        }
      });
    }
    final near = Float32List(size * size)..fillRange(0, size * size, r * r);
    var before = 0.0;
    for (final (k, p) in pieces.indexed) {
      _stroke(p, r, (i, square, along) {
        if (square >= near[i]) return;
        near[i] = square;
        z[i] = 2 + math.sqrt(r * r - square);
        material[i] = Clay.route;
        way[i] = 1 + ((before + along) / total * 254).round().clamp(0, 254);
      });
      before += lengths[k];
    }
  }

  /// Fills [rings] row by row, holes stay open. [span] gets the first cell
  /// and the one after the last.
  void _fill(List<Float32List> rings, void Function(int from, int to) span) {
    final n = size;
    var top = double.infinity, bottom = double.negativeInfinity;
    for (final r in rings) {
      for (var i = 1; i < r.length; i += 2) {
        top = math.min(top, r[i]);
        bottom = math.max(bottom, r[i]);
      }
    }
    if (!(top < n) || !(bottom > 0)) return;
    final y0 = math.max(0, top.floor()), y1 = math.min(n - 1, bottom.ceil());
    final rows = List.generate(y1 - y0 + 1, (_) => <double>[]);
    for (final r in rings) {
      final count = r.length ~/ 2;
      for (var i = 0; i < count; i++) {
        final j = (i + 1) % count;
        var ax = r[2 * i], ay = r[2 * i + 1];
        var bx = r[2 * j], by = r[2 * j + 1];
        if (ay == by) continue;
        if (ay > by) (ax, ay, bx, by) = (bx, by, ax, ay);
        final from = math.max(y0, (ay - 0.5).ceil());
        final to = math.min(y1, (by - 0.5).ceil() - 1);
        for (var y = from; y <= to; y++) {
          rows[y - y0].add(ax + (bx - ax) * (y + 0.5 - ay) / (by - ay));
        }
      }
    }
    for (final (k, row) in rows.indexed) {
      row.sort();
      for (var i = 0; i + 1 < row.length; i += 2) {
        final a = (row[i] - 0.5).ceil().clamp(0, n);
        final b = (row[i + 1] - 0.5).ceil().clamp(0, n);
        if (b > a) span((k + y0) * n + a, (k + y0) * n + b);
      }
    }
  }

  /// Visits every cell closer than [radius] to [line], with the square of
  /// the distance and how far along the line the nearest point is. A cell
  /// can come more than once.
  void _stroke(
    Float32List line,
    double radius,
    void Function(int cell, double square, double along) visit,
  ) {
    final n = size, rr = radius * radius;
    var along = 0.0;
    for (var k = 2; k + 1 < line.length; k += 2) {
      final ax = line[k - 2], ay = line[k - 1];
      final bx = line[k] - ax, by = line[k + 1] - ay;
      final square = bx * bx + by * by;
      final length = math.sqrt(square);
      final x0 = (math.min(ax, ax + bx) - radius).floor().clamp(0, n);
      final x1 = (math.max(ax, ax + bx) + radius).ceil().clamp(0, n);
      final y0 = (math.min(ay, ay + by) - radius).floor().clamp(0, n);
      final y1 = (math.max(ay, ay + by) + radius).ceil().clamp(0, n);
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final px = x + 0.5 - ax, py = y + 0.5 - ay;
          final t = square == 0
              ? 0.0
              : ((px * bx + py * by) / square).clamp(0.0, 1.0);
          final dx = px - t * bx, dy = py - t * by;
          final d = dx * dx + dy * dy;
          if (d < rr) visit(y * n + x, d, along + t * length);
        }
      }
      along += length;
    }
  }

  /// Distance of every cell inside to the nearest one outside, close to
  /// the true one, in two passes.
  Float32List _distance(bool Function(int cell) inside) {
    final n = size;
    const far = 1e6, slant = 1.41421356;
    final d = Float32List(n * n);
    for (var i = 0; i < d.length; i++) {
      d[i] = inside(i) ? far : 0;
    }
    for (var y = 1; y < n - 1; y++) {
      for (var i = y * n + 1; i < y * n + n - 1; i++) {
        var v = d[i];
        if (v == 0) continue;
        if (d[i - 1] + 1 < v) v = d[i - 1] + 1;
        if (d[i - n] + 1 < v) v = d[i - n] + 1;
        if (d[i - n - 1] + slant < v) v = d[i - n - 1] + slant;
        if (d[i - n + 1] + slant < v) v = d[i - n + 1] + slant;
        d[i] = v;
      }
    }
    for (var y = n - 2; y > 0; y--) {
      for (var i = y * n + n - 2; i > y * n; i--) {
        var v = d[i];
        if (v == 0) continue;
        if (d[i + 1] + 1 < v) v = d[i + 1] + 1;
        if (d[i + n] + 1 < v) v = d[i + n] + 1;
        if (d[i + n + 1] + slant < v) v = d[i + n + 1] + slant;
        if (d[i + n - 1] + slant < v) v = d[i + n - 1] + slant;
        d[i] = v;
      }
    }
    return d;
  }

  /// A number from 0 to 1 that is always the same for the same place, so
  /// the city looks the same every time.
  static double _noise(int x, int y) {
    var h = (x * 374761393 + y * 668265263) & 0xffffffff;
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff;
    return ((h ^ (h >> 16)) & 0xffff) / 0xffff;
  }
}
