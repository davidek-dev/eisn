import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'clay_look.dart';
import 'clay_model.dart';

/// A ball beside the city, in cells of the picture.
typedef ClayBall = ({double x, double y, double r, int material});

/// How to look at a model. Sizes are for a picture 2160 wide, as in the
/// prototype; [ClayPicture.render] scales them.
final class ClayView {
  const ClayView({
    required this.turn,
    required this.tilt,
    required this.scale,
    required this.pivot,
    required this.at,
    this.glowFade = 0.05,
    this.glowGain = 1.3,
  });

  /// Turn of the model and height of the eye, in degrees.
  final double turn;
  final double tilt;

  /// Size of a model cell.
  final double scale;

  /// The cell of the model that ends up at [at].
  final (double, double) pivot;

  /// A point on the ground: from the left, and from the middle downwards.
  final (double, double) at;
  final double glowFade;
  final double glowGain;
}

/// A finished picture, four bytes per pixel.
typedef ClayImage = ({int width, int height, Uint8List rgba});

/// Paints a [ClayModel]: the light is worked out once on the height map,
/// then every column of the picture is painted from front to back. Ported
/// from `tool/reference/clay_city/fast.c`.
abstract final class ClayPicture {
  /// [width] and [height] are those of the result, [fine] is the number of
  /// cells per pixel and direction. [rise] grows the buildings and [drawn]
  /// lays the route, both 0 to 1. [workers] isolates share the light.
  static Future<ClayImage> render({
    required ClayModel model,
    required ClayView view,
    required ClayLook look,
    required List<ClayBall> balls,
    required int width,
    required int height,
    int fine = 1,
    double rise = 1,
    double drawn = 1,
    int workers = 1,
  }) async {
    final pw = width * fine, ph = height * fine, k = pw / 2160;
    final tilt = view.tilt * math.pi / 180;
    final scene = _Scene(pw, (ph / math.sin(tilt)).ceil() + (260 * k).ceil());
    _turn(scene, model, view, k, rise, drawn);
    for (final b in balls) {
      _ball(scene, b, k, ClayModel.floor * view.scale * k);
    }

    // The light of the sky is soft: a quarter of the cells is enough for a
    // large picture.
    final coarse = fine > 1 ? 2 : 1;
    final soft = coarse == 1 ? scene : _half(scene);
    final suns = [
      for (var i = 0; i < 6; i++)
        _Ray(
          _sunTurn + (i % 3 - 1) * 0.06,
          0.66 + (i ~/ 3 - 0.5) * 0.1,
          1 / 6,
          0.5 / k,
        ),
    ];
    final skies = [
      for (var i = 0; i < 8; i++) ...[
        _Ray(i * math.pi / 4 + 0.2, 0.45, 0.45 / 8, 0.25 / k),
        _Ray(i * math.pi / 4 + 0.6, 0.95, 0.55 / 8, 0.25 / k),
      ],
    ];
    final Float32List sun, sky;
    if (workers > 1) {
      final parts = await Future.wait([
        _elsewhere(scene.w, scene.h, scene.z, suns.sublist(0, 3), 1),
        _elsewhere(scene.w, scene.h, scene.z, suns.sublist(3), 1),
        _elsewhere(soft.w, soft.h, soft.z, skies, coarse),
      ]);
      sun = parts[0];
      final second = parts[1];
      for (var i = 0; i < sun.length; i++) {
        sun[i] += second[i];
      }
      sky = parts[2];
    } else {
      sun = _light(scene.w, scene.h, scene.z, suns, 1);
      sky = _light(soft.w, soft.h, soft.z, skies, coarse);
    }
    final glow = Float32List(soft.w * soft.h);
    if (look.glow > 0) {
      for (var i = 0; i < glow.length; i++) {
        if (soft.m[i] == Clay.route) glow[i] = 1;
      }
      _blur(glow, soft.w, soft.h, math.max(1, soft.w ~/ 110));
    }
    return (
      width: width,
      height: height,
      rgba: _paint(
        scene: scene,
        soft: (w: soft.w, h: soft.h, shift: coarse - 1, sky: sky, glow: glow),
        sun: sun,
        view: view,
        look: look,
        width: width,
        height: height,
        fine: fine,
        k: k,
      ),
    );
  }

  /// The light comes from the upper left.
  static const _sunTurn = -2.45, _sunHeight = 0.66;

  static void _turn(
    _Scene s,
    ClayModel model,
    ClayView view,
    double k,
    double rise,
    double drawn,
  ) {
    final scale = view.scale * k, a = view.turn * math.pi / 180;
    final c = math.cos(a) / scale, d = math.sin(a) / scale;
    final n = model.size, z = model.z, m = model.material, way = model.way;
    final tx = view.at.$1 * k, ty = s.h / 2 + view.at.$2 * k;
    final reveal = (drawn * 255).round();
    const floor = ClayModel.floor;
    for (var y = 0, i = 0; y < s.h; y++) {
      final v = y - ty;
      for (var x = 0; x < s.w; x++, i++) {
        final u = x - tx;
        final sx = view.pivot.$1 + c * u - d * v;
        final sy = view.pivot.$2 + d * u + c * v;
        if (sx < 1 || sy < 1 || sx >= n - 2 || sy >= n - 2) {
          s.z[i] = floor * scale;
          s.m[i] = Clay.outside;
          continue;
        }
        final ix = sx.toInt(), iy = sy.toInt(), at = iy * n + ix;
        final fx = sx - ix, fy = sy - iy;
        var h =
            (z[at] * (1 - fx) + z[at + 1] * fx) * (1 - fy) +
            (z[at + n] * (1 - fx) + z[at + n + 1] * fx) * fy;
        final near =
            at + (fx >= 0.5 ? 1 : 0) + (fy >= 0.5 ? n : 0);
        var kind = m[near];
        if (kind == Clay.route && way[near] > reveal) {
          kind = Clay.road;
          h = 0;
        } else if (rise < 1 &&
            h > 3 &&
            (kind == Clay.building || kind == Clay.tree)) {
          h *= rise;
        }
        s.z[i] = h * scale;
        s.m[i] = kind;
      }
    }
  }

  static void _ball(_Scene s, ClayBall b, double k, double floor) {
    final x = b.x * k, y = s.h / 2 + b.y * k, r = b.r * k;
    final x0 = math.max(0, (x - r).floor()), y0 = math.max(0, (y - r).floor());
    final x1 = math.min(s.w - 1, (x + r).ceil());
    final y1 = math.min(s.h - 1, (y + r).ceil());
    for (var j = y0; j <= y1; j++) {
      for (var i = x0; i <= x1; i++) {
        final q = r * r - (i - x) * (i - x) - (j - y) * (j - y);
        if (q <= 0) continue;
        final h = floor + r * 0.8 + math.sqrt(q), at = j * s.w + i;
        if (h > s.z[at]) {
          s.z[at] = h;
          s.m[at] = b.material;
        }
      }
    }
  }

  static _Scene _half(_Scene s) {
    final out = _Scene(s.w ~/ 2, s.h ~/ 2);
    for (var y = 0, i = 0; y < out.h; y++) {
      var at = 2 * y * s.w;
      for (var x = 0; x < out.w; x++, i++, at += 2) {
        out.z[i] =
            (s.z[at] + s.z[at + 1] + s.z[at + s.w] + s.z[at + s.w + 1]) / 4;
        out.m[i] = s.m[at];
      }
    }
    return out;
  }

  static Future<Float32List> _elsewhere(
    int w,
    int h,
    Float32List z,
    List<_Ray> rays,
    int cell,
  ) => Isolate.run(() => _light(w, h, z, rays, cell));

  static Float32List _light(
    int w,
    int h,
    Float32List z,
    List<_Ray> rays,
    int cell,
  ) {
    final out = Float32List(w * h);
    for (final ray in rays) {
      _sweep(w, h, z, ray, cell, out);
    }
    return out;
  }

  /// One direction of light: walks over the map away from it and carries
  /// the height of the shadow along.
  static void _sweep(
    int w,
    int h,
    Float32List z,
    _Ray ray,
    int cell,
    Float32List out,
  ) {
    final dx = math.cos(ray.turn), dy = math.sin(ray.turn);
    final fall = math.tan(ray.height) * cell;
    final across = dx.abs() > dy.abs();
    // Along a "line" all cells are lit at once; steps go from line to line.
    final long = across ? h : w, lines = across ? w : h;
    final stepLine = across ? 1 : w, stepLong = across ? w : 1;
    final forward = across ? dx <= 0 : dy <= 0;
    final slope = across ? dy / dx.abs() : dx / dy.abs();
    final drop = fall * math.sqrt(1 + slope * slope);
    final base = slope.floor();
    final f = slope - base, g = 1 - f;
    final weight = ray.weight, soft = ray.soft;
    var p = Float32List(long), q = Float32List(long);
    var line = forward ? 0 : lines - 1;
    for (var i = 0, at = line * stepLine; i < long; i++, at += stepLong) {
      p[i] = z[at];
      out[at] += weight;
    }
    for (var n = 1; n < lines; n++) {
      line += forward ? 1 : -1;
      var at = line * stepLine;
      for (var i = 0; i < long; i++, at += stepLong) {
        var a = i + base, b = a + 1;
        if (a < 0) {
          a = 0;
        } else if (a >= long) {
          a = long - 1;
        }
        if (b < 0) {
          b = 0;
        } else if (b >= long) {
          b = long - 1;
        }
        final shade = p[a] * g + p[b] * f - drop;
        final here = z[at];
        if (shade > here) {
          final dark = (shade - here) * soft;
          if (dark < 1) out[at] += weight * (1 - dark);
          q[i] = shade;
        } else {
          out[at] += weight;
          q[i] = here;
        }
      }
      (p, q) = (q, p);
    }
  }

  /// Two box blurs, close enough to a soft glow.
  static void _blur(Float32List a, int w, int h, int r) {
    final other = Float32List(a.length);
    final part = 1 / (2 * r + 1);
    void pass(Float32List from, Float32List to, int n, int step, int m, int next) {
      for (var j = 0; j < m; j++) {
        final row = j * next;
        var sum = from[row] * r;
        for (var i = 0; i <= r; i++) {
          sum += from[row + math.min(i, n - 1) * step];
        }
        for (var i = 0; i < n; i++) {
          to[row + i * step] = sum * part;
          sum +=
              from[row + math.min(i + r + 1, n - 1) * step] -
              from[row + math.max(i - r, 0) * step];
        }
      }
    }

    for (var i = 0; i < 2; i++) {
      pass(a, other, w, 1, h, w);
      pass(other, a, h, w, w, 1);
    }
  }

  static Uint8List _paint({
    required _Scene scene,
    required ({int w, int h, int shift, Float32List sky, Float32List glow})
    soft,
    required Float32List sun,
    required ClayView view,
    required ClayLook look,
    required int width,
    required int height,
    required int fine,
    required double k,
  }) {
    final w = scene.w, h = scene.h, z = scene.z, kinds = scene.m;
    final pw = width * fine, ph = height * fine;
    final tilt = view.tilt * math.pi / 180;
    final se = math.sin(tilt), ce = math.cos(tilt);
    final lx = math.cos(_sunTurn) * math.cos(_sunHeight);
    final ly = math.sin(_sunTurn) * math.cos(_sunHeight);
    final lz = math.sin(_sunHeight);
    final wallFrom = math.max(0.8, math.min(2.5, 3.8 * view.scale * k));
    final low = 12 * k * math.max(1, view.scale / 0.66);
    final plate = 7 * view.scale * k + 0.6;
    final deep = ClayModel.floor * view.scale * k * 0.5;
    final far = math.max(2, (12 * k).round());
    final ahead = math.max(1, (3 * k).round());
    final fade = view.glowFade / k, gain = view.glowGain;

    // Colours as light, multiplied with sun, sky and glow beforehand.
    final sunLight = ClayLook.linear(look.sunColor);
    final skyLight = ClayLook.linear(look.skyColor);
    final routeLight = ClayLook.linear(look.materials[Clay.route]);
    final ground = ClayLook.linear(look.ground);
    final color = Float64List(11 * 3), shine = Float64List(11 * 3);
    for (var m = 0; m < 11; m++) {
      final c = ClayLook.linear(look.materials[m]);
      final own = m == Clay.route
          ? look.shine
          : m >= Clay.quiet
          ? look.shine * 0.8
          : 0.0;
      for (var i = 0; i < 3; i++) {
        color[m * 3 + i] = c[i];
        shine[m * 3 + i] = c[i] * own;
        if (m == 0) {
          sunLight[i] *= look.sun;
          skyLight[i] *= look.sky;
          routeLight[i] *= look.glow * 0.34;
        }
      }
    }
    final full = [
      for (var i = 0; i < 3; i++) 0.613 * sunLight[i] + 0.88 * skyLight[i],
    ];

    final light = Float32List(width * height * 3);
    void put(int px, int py, int kind, double a, double b, double g) {
      final at = ((py ~/ fine) * width + px ~/ fine) * 3;
      for (var i = 0; i < 3; i++) {
        final lit = a * sunLight[i] + b * skyLight[i];
        if (kind == Clay.outside) {
          final shade = lit < full[i] ? lit / full[i] : 1.0;
          light[at + i] += ground[i] * (1 - (1 - shade) * look.shadow);
        } else {
          light[at + i] +=
              color[kind * 3 + i] * (lit + g * routeLight[i]) +
              shine[kind * 3 + i];
        }
      }
    }

    int softAt(int x, int y) {
      final sx = math.min(x >> soft.shift, soft.w - 1);
      final sy = math.min(y >> soft.shift, soft.h - 1);
      return sy * soft.w + sx;
    }

    for (var x = 0; x < pw; x++) {
      var top = ph;
      if (x > 0 && x < w - 1) {
        var before = z[(h - 2) * w + x];
        for (var y = h - 2; y > 0 && top > 0; y--) {
          final i = y * w + x;
          final here = z[i];
          final sy = (y - h / 2) * se - here * ce + ph / 2;
          final s = sy <= 0 ? 0 : sy.toInt();
          if (s >= top) {
            before = here;
            continue;
          }
          final wall = here - before;
          var kind = kinds[i];
          if (wall > wallFrom) {
            // A side of something, facing the eye. Its direction comes from
            // where the ground is open to the left and right.
            var left = 0, right = 0;
            for (var d = 1; d <= far; d++) {
              final l = math.max(0, x - d), r = math.min(w - 1, x + d);
              final row = y * w, front = math.min(h - 1, y + d) * w;
              if (z[row + l] < here - 2 * k) left++;
              if (z[row + r] < here - 2 * k) right++;
              if (z[front + l] > here - 2 * k) left--;
              if (z[front + r] > here - 2 * k) right--;
            }
            final nx = ((right - left) / far).clamp(-0.9, 0.9);
            final ny = math.sqrt(1 - nx * nx);
            final face = math.max(0.0, nx * lx + ny * ly);
            final foot = math.min(h - 1, y + ahead) * w + x;
            final sunFoot = sun[foot];
            final skyFoot = soft.sky[softAt(x, math.min(h - 1, y + ahead))];
            final shineFoot = look.glow == 0
                ? 0.0
                : soft.glow[softAt(x, math.min(h - 1, y + 2 * ahead))];
            if (kind < Clay.route && here <= plate && before < deep) {
              kind = Clay.ground;
            }
            for (var p = s; p < top; p++) {
              final up = (top - p) / ce;
              final part = math.min(1.0, up / (wall + 1));
              put(
                x,
                p,
                kind,
                face * (sunFoot + (1 - sunFoot) * part * 0.5),
                (0.26 + 0.34 * part) * (0.55 + 0.45 * skyFoot),
                shineFoot == 0 ? 0 : shineFoot * math.exp(-up * fade) * gain,
              );
            }
          } else {
            var gx = (z[i - 1] - z[i + 1]) * 0.5;
            var gy = (z[i - w] - z[i + w]) * 0.5;
            if (gx.abs() > 2.5) gx = 0;
            if (gy.abs() > 2.5) gy = 0;
            final flat = 1 / math.sqrt(gx * gx + gy * gy + 1);
            final face = math.max(0.0, (gx * lx + gy * ly + lz) * flat);
            final at = softAt(x, y);
            final a = face * sun[i], b = 0.12 + 0.76 * soft.sky[at];
            final g = kind == Clay.route || look.glow == 0
                ? 0.0
                : soft.glow[at] * (here < low ? 1 : 0.12);
            for (var p = s; p < top; p++) {
              put(x, p, kind, a, b, g);
            }
          }
          top = s;
          before = here;
        }
      }
      for (var p = 0; p < top; p++) {
        put(x, p, Clay.outside, 0.613, 0.88, 0);
      }
    }

    // Back from light to the numbers of a screen, through a table.
    final tone = Uint8List(65537);
    for (var i = 0; i < tone.length; i++) {
      tone[i] = (math.pow(i / 65536, 1 / 2.2) * 255).round();
    }
    final out = Uint8List(width * height * 4);
    final share = 65536 / (fine * fine);
    for (var i = 0, j = 0, l = 0; i < width * height; i++, j += 4, l += 3) {
      for (var c = 0; c < 3; c++) {
        final v = light[l + c] * share;
        out[j + c] = tone[v >= 65536 ? 65536 : v.toInt()];
      }
      out[j + 3] = 255;
    }
    return out;
  }
}

/// A turned model, ready to be lit.
final class _Scene {
  _Scene(this.w, this.h) : z = Float32List(w * h), m = Uint8List(w * h);
  final int w;
  final int h;
  final Float32List z;
  final Uint8List m;
}

/// One direction the light comes from, with its share of the whole.
final class _Ray {
  const _Ray(this.turn, this.height, this.weight, this.soft);
  final double turn;
  final double height;
  final double weight;
  final double soft;
}
