import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'splash_icon.dart';

/// Dot positions of the startup animation. Built once, never per frame.
///
/// All points are logical pixels relative to a centre: the screen centre
/// for the e, the coral dot for the halo.
final class StartupDots {
  StartupDots._({
    required this.eDots,
    required this.eDotRadius,
    required this.haloBands,
    required this.haloRadius,
    required this.loaderDots,
    required this.loaderDistances,
  });

  factory StartupDots.build({required double haloRadius}) {
    final eDotRadius = SplashIcon.screenStroke / 2;

    // Dots along the bowl, equally spaced, both ends included.
    final bowl = SplashIcon.bowlPath().computeMetrics().single;
    final bowlSteps = (bowl.length / ePitch).round();
    final points = <Offset>[
      for (var i = 0; i <= bowlSteps; i++)
        bowl.getTangentForOffset(bowl.length * i / bowlSteps)!.position,
    ];
    // Dots along the crossbar centreline, skipping those that would sit on
    // a bowl dot where the bar meets the bowl.
    final bar = SplashIcon.screenBar;
    final barSteps = (bar.width / ePitch).round();
    for (var i = 0; i <= barSteps; i++) {
      final p = Offset(bar.left + bar.width * i / barSteps, bar.center.dy);
      if (points.every((q) => (q - p).distance > ePitch * 0.6)) points.add(p);
    }
    final eDots = Float32List(points.length * 2);
    for (var i = 0; i < points.length; i++) {
      eDots[i * 2] = points[i].dx;
      eDots[i * 2 + 1] = points[i].dy;
    }

    // Square grid with a dot at the centre, grouped by distance.
    final lists = List.generate(bandCount, (_) => <double>[]);
    final cells = (haloRadius / haloPitch).floor();
    for (var gy = -cells; gy <= cells; gy++) {
      for (var gx = -cells; gx <= cells; gx++) {
        final x = gx * haloPitch;
        final y = gy * haloPitch;
        final d = math.sqrt(x * x + y * y);
        if (d > haloRadius) continue;
        final band = math.min(
          bandCount - 1,
          (d / haloRadius * bandCount).floor(),
        );
        lists[band]
          ..add(x)
          ..add(y);
      }
    }

    // A round patch of the same square grid for the loader.
    const half = (loaderColumns - 1) / 2;
    final loader = <Offset>[];
    final distances = <double>[];
    for (var gy = -half; gy <= half; gy++) {
      for (var gx = -half; gx <= half; gx++) {
        final d = math.sqrt(gx * gx + gy * gy) / half;
        if (d > 1.05) continue;
        loader.add(Offset(gx, gy));
        distances.add(d.clamp(0.0, 1.0));
      }
    }

    return StartupDots._(
      eDots: eDots,
      eDotRadius: eDotRadius,
      haloBands: [for (final l in lists) Float32List.fromList(l)],
      haloRadius: haloRadius,
      loaderDots: loader,
      loaderDistances: distances,
    );
  }

  /// The e as dots on the centreline of the splash e: x,y pairs.
  final Float32List eDots;

  /// Half the stroke of the e, so a dot is as wide as the line it replaces.
  final double eDotRadius;

  /// Grid dots of the halo, grouped into radial bands from the centre
  /// out, so each band is drawn with one call and one size and alpha.
  final List<Float32List> haloBands;

  /// Outer radius of the halo.
  final double haloRadius;

  /// Offsets of the loader's dot-matrix disc around the dot centre, in
  /// units of the dot pitch.
  final List<Offset> loaderDots;

  /// Distance of each [loaderDots] entry from the centre, 0 to 1.
  final List<double> loaderDistances;

  /// Distance between the centres of two dots on the e.
  static const double ePitch = 7.4;

  /// Distance between two grid dots of the halo.
  static const double haloPitch = 5;

  /// Number of radial bands of the halo.
  static const int bandCount = 14;

  /// Columns of the loader disc across its diameter (draft 13).
  static const int loaderColumns = 7;
}
