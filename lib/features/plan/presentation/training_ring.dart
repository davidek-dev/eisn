import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/dots.dart';
import '../domain/run_walk_plan.dart';

/// What a stretch of a training is.
enum RingKind { easy, run, walk, stretch }

/// A stretch of a training and its length in seconds.
typedef RingPart = ({RingKind kind, int seconds});

/// The parts of a run: warm-up walk, intervals, cool-down walk and the
/// stretching after it.
List<RingPart> ringPartsOf(RunWalkSession run, {bool followUp = true}) => [
  (kind: RingKind.easy, seconds: run.warmUpWalkMinutes * 60),
  for (var i = 0; i < run.interval.repeats; i++) ...[
    (kind: RingKind.run, seconds: run.interval.runSeconds),
    if (run.interval.walkSeconds > 0)
      (kind: RingKind.walk, seconds: run.interval.walkSeconds),
  ],
  (kind: RingKind.easy, seconds: run.coolDownWalkMinutes * 60),
  if (followUp) (kind: RingKind.stretch, seconds: run.followUpMinutes * 60),
];

/// Cuts [parts] into rays of equal time: one per minute when the intervals
/// are whole minutes, finer when they are not, never more than [most].
List<({RingKind kind, double from, double to})> ringRays(
  List<RingPart> parts, {
  int most = 72,
}) {
  final total = parts.fold(0, (sum, p) => sum + p.seconds);
  if (total == 0) return const [];
  var step = parts.fold(0, (g, p) => g.gcd(p.seconds)).toDouble();
  if (total / step > most) step = total / 60;
  final count = (total / step).round();
  RingKind at(double second) {
    var end = 0;
    for (final p in parts) {
      end += p.seconds;
      if (second < end) return p.kind;
    }
    return parts.last.kind;
  }

  return [
    for (var i = 0; i < count; i++)
      (kind: at((i + 0.5) * step), from: i * step, to: (i + 1) * step),
  ];
}

/// The colours of a [ringDots] picture. [now] marks the ray of the current
/// moment while recording.
typedef RingColors = ({Color run, Color soft, Color stretch});

/// A training as a clock: one ray per minute, long rays are running.
/// Coordinates are 340 x 340.
List<Dot> ringDots(List<RingPart> parts, RingColors colors) {
  final rays = ringRays(parts);
  final dots = <Dot>[];
  // Many rays leave less room for each.
  final fit = math.min(1.0, 48 / math.max(rays.length, 1));
  for (final (i, ray) in rays.indexed) {
    final a = i / rays.length * math.pi * 2 - math.pi / 2 + 0.08;
    final reach = switch (ray.kind) {
      RingKind.run => 5,
      RingKind.walk => 2,
      _ => 1,
    };
    for (var k = 0; k < reach; k++) {
      final radius = 98 + k * 15.5;
      dots.add(
        Dot(
          170 + math.cos(a) * radius,
          170 + math.sin(a) * radius,
          (ray.kind == RingKind.run ? 2.2 + k * 0.7 : 2.8) *
              (0.55 + 0.45 * fit),
          switch (ray.kind) {
            RingKind.run => colors.run,
            RingKind.stretch => colors.stretch,
            _ => colors.soft,
          },
        ),
      );
    }
  }
  return dots;
}

/// The ring while recording: what is over, what is now and what comes.
/// [second] is the moving time.
List<Dot> liveRingDots(
  List<RingPart> parts,
  double second, {
  required Color done,
  required Color next,
  required Color here,
}) {
  final rays = ringRays(parts);
  final dots = <Dot>[];
  final fit = 0.55 + 0.45 * math.min(1.0, 48 / math.max(rays.length, 1));
  for (final (i, ray) in rays.indexed) {
    final a = i / rays.length * math.pi * 2 - math.pi / 2 + 0.08;
    final now = second >= ray.from && second < ray.to;
    final run = ray.kind == RingKind.run;
    for (var k = 0; k < 5; k++) {
      final on = now || run || k < (ray.kind == RingKind.walk ? 2 : 1);
      final radius = 98 + k * 15.5;
      dots.add(
        Dot(
          170 + math.cos(a) * radius,
          170 + math.sin(a) * radius,
          now
              ? (4.4 + k * 0.9) * fit
              : !on
              ? 1.2
              : (run ? 3 + k * 0.85 : 3) * fit,
          now
              ? here
              : on && second >= ray.to
              ? done
              : next,
        ),
      );
    }
  }
  return dots;
}

/// The morning routine as a clock: 32 short rays, every fourth is long.
List<Dot> routineRingDots(Color strong, Color soft) => [
  for (var i = 0; i < 32; i++)
    for (var k = 0; k < (i % 4 == 1 ? 5 : 1); k++)
      Dot(
        170 + math.cos(i / 32 * math.pi * 2 - math.pi / 2) * (98 + k * 15.5),
        170 + math.sin(i / 32 * math.pi * 2 - math.pi / 2) * (98 + k * 15.5),
        i % 4 == 1 ? 2.2 + k * 0.7 : 2.8,
        i % 4 == 1 ? strong : soft,
      ),
];
