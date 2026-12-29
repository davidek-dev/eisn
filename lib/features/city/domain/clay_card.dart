import 'dart:math' as math;

import '../../../core/design/dot_digits.dart';
import 'clay_model.dart';
import 'clay_picture.dart';
import 'shown_route.dart';

/// The two shared pictures: the city as a plate inside the training, and
/// the same city from close.
enum ShareFrame { ring, near }

/// One spoke of the training around the city.
final class ShareSpoke {
  const ShareSpoke.run(this.balls) : material = Clay.route;
  const ShareSpoke.walk() : balls = 2, material = Clay.quiet;
  const ShareSpoke.routine() : balls = 1, material = Clay.routine;
  const ShareSpoke.quiet() : balls = 1, material = Clay.quiet;

  /// 1 to 5.
  final int balls;
  final int material;

  bool get isRun => material == Clay.route;
}

/// Where the parts of a shared picture are. Numbers are for a picture 2160
/// wide and 3840 high, like a phone story.
abstract final class ShareLayout {
  static const width = 2160.0, height = 3840.0;
  static const _left = 230.0, _digit = 73.0;

  /// Metres from the middle of the plate to its rim. The plate from close
  /// always shows the same piece of city.
  static double reachOf(ShareFrame frame, ShownRoute route) => switch (frame) {
    ShareFrame.ring => math.max(route.reach * 1.12, 320),
    ShareFrame.near => 500,
  };

  static ClayView viewOf(ShareFrame frame, {double turn = 0}) =>
      switch (frame) {
        ShareFrame.ring => ClayView(
          turn: 14 + turn,
          tilt: 56,
          scale: 0.66,
          pivot: const (_middle, _middle),
          at: const (width / 2, -760),
        ),
        ShareFrame.near => ClayView(
          turn: -58 + turn,
          tilt: 32,
          scale: 1.74,
          pivot: const (_corner, _corner),
          at: const (width * 0.3, 145),
          glowFade: 0.016,
          glowGain: 4.2,
        ),
      };

  static const _middle = ClayModel.radius + ClayModel.pad + 0.0;
  static const _corner = 2.0 * ClayModel.radius + ClayModel.pad - 210;

  /// How the distance is set in balls: distance between two balls and
  /// where the number ends.
  static ({double step, double end}) digitsOf(String km) {
    final units = _units(km);
    final step = math.min(_digit, (width - 2 * _left - 220) / units);
    return (step: step, end: _left + units * step);
  }

  static double _units(String text) {
    var units = 0.0;
    for (final c in text.split('')) {
      units += DotDigits.width(c) + 1;
    }
    return units - 1;
  }

  /// All balls of a picture: the training and the distance.
  static List<ClayBall> balls(
    ShareFrame frame,
    String km,
    List<ShareSpoke> spokes,
  ) {
    final view = viewOf(frame);
    final tilt = view.tilt * math.pi / 180;
    // Distance on the ground for a height on the picture.
    double ground(double y) =>
        (y - height / 2 + ClayModel.floor * view.scale * math.cos(tilt)) /
        math.sin(tilt);
    final out = <ClayBall>[];
    void ball(double x, double y, double r, int material) =>
        out.add((x: x, y: y, r: r, material: material));

    if (frame == ShareFrame.ring) {
      const unit = ClayModel.radius * 0.66;
      final (cx, cy) = view.at;
      for (final (i, s) in spokes.indexed) {
        final a = i / spokes.length * 2 * math.pi - math.pi / 2 + 0.08;
        for (var b = 0; b < s.balls; b++) {
          final far = unit * (1.105 + b * 0.092);
          ball(
            cx + math.cos(a) * far,
            cy + math.sin(a) * far,
            unit * 0.026 * (s.isRun ? 0.85 + b * 0.27 : 0.8),
            s.material,
          );
        }
      }
    } else if (spokes.isNotEmpty) {
      final step = (width - 2 * _left) / math.max(1, spokes.length - 1);
      for (final (i, s) in spokes.indexed) {
        ball(
          _left + i * step,
          ground(2400),
          math.min(step * 0.44, s.isRun ? 11.0 + 2 * s.balls : 10),
          s.material,
        );
      }
    }

    final (:step, end: _) = digitsOf(km);
    var x = _left;
    // Seen at a slant, so the rows lie further apart on the ground.
    final down = step / (0.35 + 0.65 * math.sin(tilt));
    final top = ground(digitsBottom) - 6 * down;
    for (final c in km.split('')) {
      for (final (row, col) in DotDigits.dots(c)) {
        ball(x + col * step, top + row * down, step * 0.41, Clay.digit);
      }
      x += (DotDigits.width(c) + 1) * step;
    }
    return out;
  }

  /// Where the lowest row of the distance stands on the picture.
  static const digitsBottom = 3085.0;

  /// The best corner to look at from close: where most of the run can be
  /// seen. Gives the middle of the plate in metres and its quarter turn.
  static ({(double, double) offset, int quarter}) nearCorner(
    ShownRoute route,
  ) {
    final reach = reachOf(ShareFrame.near, route);
    final s = ClayModel.radius / reach;
    const inward = 300.0;
    final points = <(double, double)>[
      for (final piece in route.pieces)
        for (var i = 0; i + 1 < piece.length; i += 2) (piece[i], piece[i + 1]),
    ];
    var best = (offset: (0.0, 0.0), quarter: 0);
    var most = -1.0;
    final skip = math.max(1, points.length ~/ 60);
    final step = math.max(1, points.length ~/ 400);
    for (var q = 0; q < 4; q++) {
      for (var i = 0; i < points.length; i += skip) {
        final (px, py) = _quarter(points[i], q);
        final back = (ClayModel.radius - inward) / s;
        final (cx, cy) = (px - back, py - back);
        var seen = 0.0;
        for (var j = 0; j < points.length; j += step) {
          final (x, y) = _quarter(points[j], q);
          final a = reach - (x - cx), b = reach - (y - cy);
          if (a < 0 || b < 0 || (a + b) * s > 1900) continue;
          // Close to the eye counts more.
          seen += 1.5 - (a + b) * s / 1900;
        }
        if (seen > most) {
          most = seen;
          best = (offset: _quarter((cx, cy), (4 - q) % 4), quarter: q);
        }
      }
    }
    return best;
  }

  static (double, double) _quarter((double, double) p, int q) => switch (q) {
    0 => p,
    1 => (-p.$2, p.$1),
    2 => (-p.$1, -p.$2),
    _ => (p.$2, -p.$1),
  };
}
