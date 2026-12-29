import 'dart:math' as math;
import 'dart:ui' show Color;

import '../../../core/design/dot_digits.dart';
import '../../../core/design/dots.dart';
import '../domain/goal.dart';

/// The pictures of the goals and the moment one is unlocked. Ported from
/// `tool/reference/goals/shapes.js`, which holds the approved design.
///
/// A picture is a list of cells between -1 and 1. Level 0 waits, 1 is quiet,
/// 2 is lit, 3 is hot; the metal says which colours that means.
typedef Cell = (double x, double y, double r, int level);

/// Draws [goal] at progress [p] (0 to 1). [w] is the running time that moves
/// the light, [step] the metal as a size: a ladder shows the same picture,
/// one size up per metal.
List<Cell> goalCells(Goal goal, double p, double w, int step) => switch (goal) {
  Goal.distance => _number([5, 10, 21, 42, 226][step], p, w),
  Goal.runs => _runs(p, w, step),
  Goal.weeks => _suns(p, w, step),
  Goal.nonStop => _nonStop(p, w, math.min(step, 3)),
  Goal.places => _places(p, w, math.max(1, step)),
  Goal.newWays => _loops(p, w, math.min(step, 2)),
  Goal.sameLoop => _lanes(p, w, math.min(step, 3)),
  Goal.afterDark => _moon(p, w, math.min(step, 2)),
  Goal.beforeSunrise => _sunUp(p, w, math.min(step, 2)),
  Goal.routine => _stack(p, w, math.min(step, 2)),
  Goal.hours => _hours(p, w, step.clamp(1, 3)),
  Goal.likeAClock => _swing(p, w, math.min(step, 2)),
  Goal.wellRested => _breath(p, w, math.min(step, 2)),
  Goal.firstRun => _first(p, w),
  Goal.goodCall => _goodCall(p, w),
  Goal.fullWeek => _flower(p, w),
  Goal.comeback => _comeback(p, w),
  Goal.newYear => _newYear(p, w),
  Goal.fasterAtTheEnd => _faster(p, w),
};

const _golden = 2.39996;
const _tau = math.pi * 2;

double _pow(double a, double b) => math.pow(a, b).toDouble();
double _hypot(double a, double b) => math.sqrt(a * a + b * b);

/// Remainder that is never negative.
double _wrap(double v, [double by = 1]) => ((v % by) + by) % by;

List<Cell> _digits(int number, double pitch, double r) {
  final text = '$number';
  final width = (text.length * 6 - 1) * pitch;
  return [
    for (var k = 0; k < text.length; k++)
      for (var row = 0; row < 7; row++)
        for (var c = 0; c < 5; c++)
          if (DotDigits.lit(text[k], row, c))
            (
              -width / 2 + pitch / 2 + (k * 6 + c) * pitch,
              (row - 3) * pitch,
              r,
              2,
            ),
  ];
}

List<Cell> _number(int number, double p, double w) {
  final long = '$number'.length;
  final cells = _digits(
    number,
    long > 2
        ? 0.112
        : long > 1
        ? 0.165
        : 0.24,
    long > 2
        ? 0.046
        : long > 1
        ? 0.069
        : 0.1,
  );
  return [
    for (final (x, y, r, _) in cells)
      if ((y + 1) / 2 >= 1 - p * 1.1)
        (x, y, r, (x + y - (w * 0.9 % 3.4 - 1.7)).abs() < 0.14 ? 3 : 2)
      else
        (x, y, r * 0.3, 0),
  ];
}

List<Cell> _runs(double p, double w, int t) {
  final n = [10, 50, 100, 300, 1000][t];
  final spread = [0.235, 0.128, 0.093, 0.0545, 0.0302][t];
  final r0 = [0.085, 0.045, 0.034, 0.02, 0.011][t];
  final arms = [0, 0, 0, 3, 5][t];
  return [
    for (var i = 0; i < n; i++)
      () {
        final q = math.sqrt(i + 0.6);
        final radius = spread * q * (1 + 0.03 * math.sin(w * 2.4 - q * 0.7));
        final a = i * _golden + w * (0.12 + t * 0.05);
        final on = i < p * n;
        final light = arms > 0
            ? math.max(0.0, math.sin(a * arms - radius * 7 + w * 0.8))
            : 0.5 + 0.5 * math.sin(w * 2 - q * 0.8);
        return (
          math.cos(a) * radius,
          math.sin(a) * radius,
          on ? r0 * (0.72 + 0.75 * light) : r0 * 0.35,
          !on
              ? 0
              : arms > 0
              ? (light > 0.86
                    ? 3
                    : light > 0.25
                    ? 2
                    : 1)
              : i > n * 0.87
              ? 3
              : i < n * 0.3
              ? 1
              : 2,
        );
      }(),
  ];
}

List<Cell> _suns(double p, double w, int t) {
  final n = [3, 12, 26, 52, 104][t];
  final reach = t == 4 ? 5 : 7;
  final r = [0.07, 0.05, 0.034, 0.024, 0.016][t];
  return [
    for (var i = 0; i < n; i++)
      for (var k = 0; k < reach; k++)
        () {
          final a = i / n * _tau - math.pi / 2 + w * 0.05;
          final on = i < p * n;
          final wave = _wrap(i / n - w * 0.22);
          final gap = t == 4 && i.isOdd ? 0.06 : 0.0;
          final radius = 0.26 + gap + k * (0.68 - gap) / (reach - 1);
          final rest = reach == 7 && (k == 0 || k == 4);
          return (
            math.cos(a) * radius,
            math.sin(a) * radius,
            on
                ? r * (rest ? 0.5 : 0.75 + k * 0.07) * (wave > 0.9 ? 1.25 : 1)
                : r * 0.3,
            !on
                ? 0
                : wave > 0.93
                ? 3
                : rest
                ? 1
                : 2,
          );
        }(),
  ];
}

List<Cell> _nonStop(double p, double w, int t) => [
  ..._digits(
    [5, 30, 60, 120][t],
    [0.155, 0.088, 0.08, 0.05][t],
    [0.062, 0.036, 0.033, 0.021][t],
  ),
  for (var l = 0; l <= t; l++)
    for (var i = 0; i < (62 * (0.92 - l * 0.125) / 0.92).round(); i++)
      () {
        final radius = 0.92 - l * 0.125;
        final s = i / (62 * radius / 0.92).round();
        final a = s * _tau * (l.isOdd ? -1 : 1) - math.pi / 2;
        final on = (l + s) / (t + 1) < p;
        final h = _wrap(s - w * (0.32 + l * 0.17));
        return (
          math.cos(a) * radius,
          math.sin(a) * radius,
          on ? 0.024 + 0.018 * h * h * h : 0.012,
          !on
              ? 0
              : h > 0.95
              ? 3
              : h > 0.45
              ? 2
              : 1,
        );
      }(),
];

const _hamburg = [
  '..1..',
  '..1..',
  '.111.',
  '.111.',
  '.111.',
  '11111',
  '11111',
];
const _towns = [
  ['1..1', '1..1', '1111', '1111', '1111', '1111'],
  [
    '..1..',
    '..1..',
    '..1..',
    '.111.',
    '.111.',
    '..1..',
    '..1..',
    '.111.',
    '.111.',
  ],
  ['..1111', '111111', '1.1.11', '111111', '1.1.11', '111111'],
  [
    '...1....',
    '...1....',
    '..11..1.',
    '..11.11.',
    '1.11.11.',
    '11111111',
    '11111111',
    '11111111',
    '11111111',
  ],
];

List<Cell> _places(double p, double w, int t) {
  const pitch = 0.068;
  final cells = <Cell>[];
  void put(List<String> rows, double x, int Function(int row) level) {
    for (final (j, row) in rows.indexed) {
      for (var i = 0; i < row.length; i++) {
        if (row[i] != '1') continue;
        cells.add((
          x + (i - (row.length - 1) / 2) * pitch,
          0.66 - (rows.length - 1 - j) * pitch,
          0.026,
          level(j),
        ));
      }
    }
  }

  final to = t == 4 ? 0.7 : 0.76;
  put(_hamburg, -0.78, (_) => 1);
  put(
    _towns[t - 1],
    to,
    (j) => p <= 0.97
        ? 0
        : math.sin(w * 3 - j) > 0.7
        ? 3
        : 2,
  );
  final high = [0.4, 0.5, 0.66, 0.86, 1.05][t];
  final end = t == 4 || t == 2 ? -0.02 : 0.16;
  (double, double) at(double s) => (
    -0.78 + (to + 0.78) * s,
    0.1 + (end - 0.1) * s - math.sin(s * math.pi) * high,
  );
  for (var i = 0; i < 52; i++) {
    final s = i / 51;
    final (x, y) = at(s);
    final on = s <= p;
    final h = _wrap(s - w * 0.4);
    cells.add((
      x,
      y,
      on ? 0.02 + 0.014 * h : 0.011,
      !on
          ? 0
          : h > 0.94
          ? 3
          : 2,
    ));
  }
  for (var c = 1; c < t; c++) {
    for (var i = 0; i < 26; i++) {
      final s = i / 25;
      final (x, y) = at(s);
      cells.add((x, y + c * 0.095 * math.sin(s * math.pi), 0.011, 0));
    }
  }
  final (hx, hy) = at(p);
  return cells
    ..add((hx, hy, 0.07, 3))
    ..addAll([
      for (var i = -10; i <= 10; i++)
        (i * 0.098, 0.76, 0.013, i / 10 < p * 2 - 1 ? 1 : 0),
    ]);
}

List<Cell> _loops(double p, double w, int t) {
  final n = [3, 10, 25][t];
  final m = [34, 26, 17][t];
  final cells = <Cell>[(0, 0, 0.07 + 0.008 * math.sin(w * 5), 3)];
  for (var l = 0; l < n; l++) {
    final dir = l / n * _tau - math.pi / 2;
    final g = (p * n - l).clamp(0.0, 1.0);
    final length = 0.94 - (t > 0 ? (l * 7 % 4) * 0.075 : 0);
    final wide = [0.36, 0.2, 0.085][t];
    for (var i = 1; i < m; i++) {
      final s = i / m;
      final a = s * _tau;
      final out = (1 - math.cos(a)) / 2;
      final u = out * length;
      final v = math.sin(a) * wide * (0.6 + 0.8 * out);
      final on = s <= g;
      final h = _wrap(s - w * 0.35 - l * 0.13);
      cells.add((
        math.cos(dir) * u - math.sin(dir) * v,
        math.sin(dir) * u + math.cos(dir) * v,
        on ? [0.032, 0.022, 0.015][t] * (0.8 + 0.7 * h * h) : 0.01,
        !on
            ? 0
            : h > 0.93
            ? 3
            : h > 0.4
            ? 2
            : 1,
      ));
    }
  }
  return cells;
}

List<Cell> _lanes(double p, double w, int t) {
  final n = [3, 5, 6, 7][t];
  final gap = 0.62 / n;
  const l0 = 0.3;
  final cells = <Cell>[];
  for (var l = 0; l < n; l++) {
    final r = 0.2 + l * gap;
    final around = 4 * l0 + 2 * math.pi * r;
    final count = (around / math.max(0.082, gap * 0.8)).round();
    for (var i = 0; i < count; i++) {
      final s = i / count * around;
      final double x, y;
      if (s < 2 * l0) {
        (x, y) = (-l0 + s, r);
      } else if (s < 2 * l0 + math.pi * r) {
        final a = (s - 2 * l0) / r;
        (x, y) = (l0 + math.sin(a) * r, math.cos(a) * r);
      } else if (s < 4 * l0 + math.pi * r) {
        (x, y) = (l0 - (s - 2 * l0 - math.pi * r), -r);
      } else {
        final a = (s - 4 * l0 - math.pi * r) / r;
        (x, y) = (-l0 - math.sin(a) * r, -math.cos(a) * r);
      }
      final on = (l + i / count) / n < p;
      final h = _wrap(i / count - w * (0.4 - l * 0.03) - l * 0.21);
      cells.add((
        x * 0.94,
        y * 0.94,
        !on
            ? 0.011
            : h > 0.965
            ? 0.056
            : gap * 0.2 + 0.012 * h * h,
        !on
            ? 0
            : h > 0.965
            ? 3
            : h > 0.55
            ? 2
            : 1,
      ));
    }
  }
  return cells;
}

List<Cell> _moon(double p, double w, int t) {
  // Where the terminator sits: a sickle, half a moon, the full moon.
  final cells = <Cell>[];
  const craters = [
    (-0.2, -0.22, 0.17),
    (0.2, 0.12, 0.13),
    (-0.12, 0.34, 0.11),
    (0.3, -0.3, 0.08),
  ];
  for (var j = -7; j <= 7; j++) {
    for (var i = -7; i <= 7; i++) {
      final x = i * 0.098, y = j * 0.098;
      if (_hypot(x, y) > 0.7) continue;
      final edge = math.sqrt(math.max(0, 0.49 - y * y));
      final lit = switch (t) {
        0 => x < -edge * (0.42 + 0.58 * (1 - p)),
        1 => x < edge * (p - 1) + 0.04,
        _ => x <= edge * (2 * p - 1) + 0.04,
      };
      if (!lit) {
        cells.add((x, y, 0.01, 0));
        continue;
      }
      final hole =
          t == 2 && craters.any((c) => _hypot(x - c.$1, y - c.$2) < c.$3);
      cells.add((
        x,
        y,
        hole ? 0.022 : 0.042,
        hole
            ? 1
            : _hypot(x + 0.38, y + 0.2) < 0.2 + 0.03 * math.sin(w * 3)
            ? 3
            : 2,
      ));
    }
  }
  for (var i = 0; i < [6, 18, 40][t]; i++) {
    final a = i * _golden + 0.6;
    final r = 0.86 + (i * 0.618 % 1) * 0.3;
    final z = math.max(0.0, math.sin(w * 2.1 + i * 1.7));
    cells.add((
      math.cos(a) * r,
      math.sin(a) * r,
      (0.01 + 0.026 * z) * p,
      z > 0.75 ? 3 : 1,
    ));
  }
  return cells;
}

List<Cell> _sunUp(double p, double w, int t) {
  final r0 = [0.36, 0.44, 0.52][t];
  final cy = 0.75 - [0.55, 0.78, 1.0][t] * p;
  const horizon = 0.42;
  final n = [7, 11, 18][t];
  return [
    for (var j = -9; j <= 9; j++)
      for (var i = -6; i <= 6; i++)
        if (_hypot(i * 0.1, j * 0.1) <= r0 && cy + j * 0.1 < horizon - 0.03)
          (
            i * 0.1,
            cy + j * 0.1,
            0.042,
            _hypot(i * 0.1, j * 0.1) < 0.16 + 0.05 * math.sin(w * 4) ? 3 : 2,
          ),
    for (var i = 0; i < n; i++)
      for (var k = 0; k < 2 + t; k++)
        if (t > 1 ? i / n * _tau : math.pi + (i + 0.5) / n * math.pi
            case final a)
          if (cy + math.sin(a) * (r0 + 0.13 + k * 0.1) < horizon - 0.03)
            (
              math.cos(a) * (r0 + 0.13 + k * 0.1),
              cy + math.sin(a) * (r0 + 0.13 + k * 0.1),
              (0.016 + 0.008 * (1 + math.sin(w * 4 - k * 1.2))) * p,
              math.sin(w * 4 - k * 1.2) > 0.3 ? 2 : 1,
            ),
    for (var j = 0; j < 4; j++)
      for (var i = -9; i <= 9; i++)
        if ((i * 0.105).abs() <= 0.98 - j * 0.16)
          (
            i * 0.105,
            horizon + 0.07 + j * 0.12,
            0.016 +
                0.018 * math.max(0, math.sin(w * 3 + i * 0.9 + j * 1.7)) * p,
            (i * 0.105).abs() < r0 * p ? 2 : 1,
          ),
  ];
}

List<Cell> _stack(double p, double w, int t) {
  final n = [4, 10, 14][t];
  final g = 1.84 / math.max(n, 5.2);
  final total = n * (n + 1) ~/ 2;
  final cells = <Cell>[];
  var i = 0;
  for (var r = 0; r < n; r++) {
    for (var c = 0; c < n - r; c++, i++) {
      final k = ((p * (total + 6) - i) / 6).clamp(0.0, 1.0);
      final x = (c - (n - r - 1) / 2) * g;
      final y = 0.78 - r * g * 0.87;
      if (k <= 0) {
        cells.add((x, y, 0.012, 0));
        continue;
      }
      final land = 1 - _pow(1 - k, 2);
      final shine = math.sin(w * 2.2 - r * 0.55 - c * 0.3);
      cells.add((
        x,
        y - (1 - land) * 0.9,
        g * (t > 0 ? 0.4 : 0.38),
        r == n - 1 || shine > 0.8
            ? 3
            : shine > -0.4
            ? 2
            : 1,
      ));
    }
  }
  return cells;
}

List<Cell> _hours(double p, double w, int t) {
  final n = [10, 10, 24, 25][t];
  final reach = [3, 3, 5, 6][t];
  return [
    for (var h = 0; h < n; h++)
      for (var k = 0; k < reach; k++)
        () {
          final a = h / n * _tau - math.pi / 2;
          final on = h < p * n;
          final d = _wrap(h / n - w * 0.22);
          final r = 0.94 - (reach - 1 - k) * 0.093;
          return (
            math.cos(a) * r,
            math.sin(a) * r,
            on ? 0.024 + k * 0.005 + (d > 0.93 ? 0.012 : 0) : 0.011,
            !on
                ? 0
                : d > 0.93
                ? 3
                : d > 0.5
                ? 2
                : 1,
          );
        }(),
    ..._digits(
      [10, 10, 24, 100][t],
      [0.1, 0.1, 0.072, 0.05][t],
      [0.041, 0.041, 0.03, 0.021][t],
    ),
  ];
}

List<Cell> _swing(double p, double w, int t) {
  final a = math.sin(w * 3.1) * [0.62, 0.42, 0.24][t];
  final n = [8, 12, 16][t];
  final wide = [0.78, 0.66, 0.5][t];
  return [
    for (var i = 0; i < n; i++)
      if (-wide + i * 2 * wide / (n - 1) case final b)
        if ((b - a).abs() < wide / n * 1.3 case final near)
          (
            math.sin(b) * 1.18,
            0.72 - math.cos(b) * 1.5,
            i >= p * n
                ? 0.016
                : near
                ? 0.07
                : [0.055, 0.04, 0.028][t],
            i >= p * n
                ? 0
                : near
                ? 3
                : 2,
          ),
    for (var i = 0; i < 11; i++)
      (
        math.sin(a) * (0.12 + i * 0.105) * 0.8,
        0.72 - math.cos(a) * (0.12 + i * 0.105),
        i == 7 ? 0.075 : 0.026,
        i == 7 ? 3 : 1,
      ),
    for (var r = 0; r < 4; r++)
      for (var i = -3 - r; i <= 3 + r; i++)
        (i * 0.1, 0.74 + r * 0.095, 0.026, r > 0 ? 1 : 2),
  ];
}

List<Cell> _breath(double p, double w, int t) {
  final n = [3, 5, 7][t];
  final b = 0.5 + 0.5 * math.sin(w * 1.15);
  return [
    for (var l = 0; l < n; l++)
      if ((l + 1) / n case final f)
        for (var i = 0; i < (10 + f * 44).round(); i++)
          if (i / (10 + f * 44).round() * _tau +
                  l * 0.2 +
                  w * 0.06 * (l.isOdd ? 1 : -1)
              case final a)
            if (f * (0.55 + 0.37 * (0.35 + 0.65 * b)) case final r)
              (
                math.cos(a) * r,
                math.sin(a) * r,
                l < p * n ? 0.034 - 0.018 * f + 0.008 * b : 0.011,
                l >= p * n
                    ? 0
                    : l == 0
                    ? 3
                    : f < 0.62
                    ? 2
                    : 1,
              ),
    (0, 0, 0.06 + 0.03 * b, 3),
  ];
}

List<Cell> _first(double p, double w) => [
  for (var i = 0; i < 26; i++)
    if (i / 25 case final s)
      (
        -0.82 + 1.5 * s,
        0.72 - 1.45 * _pow(s, 1.9),
        0.018 + 0.085 * _pow(s, 1.6),
        s > p
            ? 0
            : (s - w % 1.4).abs() < 0.06 || s > p - 0.04
            ? 3
            : 2,
      ),
];

List<Cell> _goodCall(double p, double w) => [
  for (final side in [-1, 1])
    for (var j = -4; j <= 4; j++)
      for (var i = -1; i <= 1; i++)
        if ((4 - j) / 8 <= p * 1.2 case final on)
          (
            side * 0.3 + i * 0.115,
            j * 0.115,
            on ? 0.047 : 0.018,
            on ? 2 : 0,
          ),
  for (var k = 0; k < 2; k++)
    for (var i = 0; i < 34; i++)
      if (0.8 + _wrap(w * 0.35 + k * 0.5) * 0.55 case final r)
        (
          math.cos(i / 34 * _tau) * r,
          math.sin(i / 34 * _tau) * r,
          math.max(0, 0.034 * (1.4 - r) / 0.6 * p + 0.002),
          1,
        ),
];

List<Cell> _flower(double p, double w) {
  const petal = [
    (0.24, 0.0),
    (0.4, -0.13),
    (0.4, 0.13),
    (0.42, 0.0),
    (0.58, -0.17),
    (0.58, 0.17),
    (0.6, 0.0),
    (0.75, -0.11),
    (0.75, 0.11),
    (0.78, 0.0),
    (0.92, 0.0),
  ];
  return [
    (0, 0, 0.075, 3),
    for (var d = 0; d < 7; d++)
      for (final (i, (r, off)) in petal.indexed)
        () {
          final g = (p * 7 - d).clamp(0.0, 1.0);
          final a =
              d / 7 * _tau -
              math.pi / 2 +
              math.sin(w * 1.6 + d) * 0.03 +
              off / math.max(0.4, r) * 1.25 * g;
          final q = 0.24 + (r - 0.24) * (0.25 + 0.75 * g);
          return (
            math.cos(a) * q,
            math.sin(a) * q,
            g > 0 ? 0.03 + 0.016 * (1 - (r - 0.55).abs()) : 0.012,
            g <= 0
                ? 0
                : i == 10
                ? 3
                : i == 0
                ? 1
                : 2,
          );
        }(),
  ];
}

List<Cell> _comeback(double p, double w) {
  (double, double) at(double s) {
    if (s < 0.22) {
      final g = s / 0.22;
      return (-0.92 + g * 0.42, 0.72 - 1.05 * (1 - g * g));
    }
    if (s < 0.5) {
      final g = (s - 0.22) / 0.28;
      return (-0.5 + g * 0.5, 0.72 - 1.8 * g * (1 - g));
    }
    final g = (s - 0.5) / 0.5;
    return (g * 0.9, 0.72 - 1.55 * (1 - _pow(1 - g, 2)));
  }

  final (bx, by) = at(p);
  return [
    for (var i = 0; i <= 54; i++)
      if (at(i / 54) case (final x, final y))
        (
          x,
          y,
          i / 54 <= p ? 0.022 + 0.02 * i / 54 : 0.012,
          i / 54 > p
              ? 0
              : i > 27
              ? 2
              : 1,
        ),
    (bx, by, 0.11 + 0.012 * math.sin(w * 5), 3),
    for (var i = -8; i <= 8; i++) (i * 0.115, 0.88, 0.014, 0),
  ];
}

List<Cell> _newYear(double p, double w) {
  const rockets = [
    (-0.42, -0.3, 0.55, 0.0),
    (0.45, -0.5, 0.48, 0.37),
    (0.08, 0.12, 0.72, 0.7),
  ];
  final cells = <Cell>[];
  for (final (b, (cx, cy, size, phase)) in rockets.indexed) {
    final c = _wrap(w * 0.42 + phase);
    if (c < 0.22) {
      for (var k = 0; k < 6; k++) {
        cells.add((
          cx,
          0.95 - (0.95 - cy) * (c / 0.22) + k * 0.06,
          0.03 - k * 0.004,
          2,
        ));
      }
      continue;
    }
    final e = (c - 0.22) / 0.78;
    final r = size * (1 - _pow(1 - e, 3));
    for (var i = 0; i < 18; i++) {
      final a = i / 18 * _tau + b;
      for (var k = 0; k < 4; k++) {
        final q = r * (1 - k * 0.16);
        cells.add((
          cx + math.cos(a) * q,
          cy + math.sin(a) * q + e * e * 0.22,
          (0.042 - k * 0.007) * (1 - e * 0.75) * p,
          k == 0 && e < 0.6
              ? 3
              : e > 0.75
              ? 1
              : 2,
        ));
      }
    }
  }
  return cells;
}

List<Cell> _faster(double p, double w) => [
  for (var c = 0; c < 4; c++)
    for (var j = -5; j <= 5; j++)
      for (var k = 0; k < 2; k++)
        if (-0.78 + c * 0.42 + (5 - j.abs()) * 0.085 + k * 0.095
            case final x)
          if (_wrap(x * 0.55 - w * 1.5) case final f)
            (
              x,
              j * 0.115,
              c < p * 4 ? 0.022 + 0.034 * _pow(1 - f, 2) + c * 0.003 : 0.012,
              c >= p * 4
                  ? 0
                  : f < 0.16
                  ? 3
                  : f < 0.62
                  ? 2
                  : 1,
            ),
];

/// A repeatable random number from 0 to 1.
double _chance(int i) {
  final v = math.sin(i * 127.1 + 11.7) * 43758.5453;
  return v - v.floorToDouble();
}

/// Length of the unlock moment in its own time. One unit is 55 ms.
const double unlockLength = 170;
const Duration unlockDuration = Duration(milliseconds: 55 * 170);

/// The moment a goal is unlocked, at time [t] from 0 to [unlockLength]:
/// loose dots fly together, the picture comes alive, a shock wave follows
/// from bronz. on, and sparks from gold on. [colors] are the four levels of
/// the metal; the picture is drawn around [center] with radius [size].
List<Dot> unlockDots(
  Goal goal,
  Metal metal,
  double t, {
  required List<Color> colors,
  required double center,
  required double middle,
  required double size,
}) {
  final step = metal.index;
  final e = 1 - _pow(1 - math.min(1, t / 20), 3);
  final p = ((t - 12) / 44).clamp(0.0, 1.0);
  final q = 1 - _pow(1 - p, 2);
  final w = math.max(0.0, t - 12) / 26;
  final boom = t - 58;
  final out = <Dot>[];
  void add(double x, double y, double r, Color c) => out.add(
    Dot(center + x * size, middle + y * size, math.max(0.3, r * size), c),
  );
  for (final (i, (x, y, r, level)) in goalCells(goal, q, w, step).indexed) {
    final a = _chance(i) * _tau + (1 - e) * 2;
    final far = (1.3 + _chance(i + 500) * 1.3) * (1 - e);
    final hit =
        boom > 0 && boom < 14 && (_hypot(x, y) - boom / 9).abs() < 0.14;
    add(
      x * e + math.cos(a) * far,
      y * e + math.sin(a) * far,
      r * (hit ? 1.35 : 1),
      hit ? colors[3] : colors[level],
    );
  }
  if (boom > 0) {
    for (var k = 0; k < math.min(3, step); k++) {
      final b = boom - k * 7;
      if (b <= 0 || b >= 32) continue;
      for (var i = 0; i < 44; i++) {
        final a = i / 44 * _tau + k * 0.07;
        final r = 0.6 + b * 0.055;
        add(
          math.cos(a) * r,
          math.sin(a) * r,
          0.026 * (1 - b / 32),
          colors[2],
        );
      }
    }
    if (boom < 60 && step >= 3) {
      for (var i = 0; i < 70; i++) {
        final a = _chance(i + 40) * _tau;
        final way = 0.5 + (0.03 + _chance(i + 90) * 0.055) * boom;
        add(
          math.cos(a) * way,
          math.sin(a) * way + 0.00055 * boom * boom,
          (0.014 + _chance(i) * 0.03) * (1 - boom / 60),
          colors[_chance(i + 7) > 0.6 ? 3 : 2],
        );
      }
    }
  }
  return out;
}
