import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// One lit column of the dot block: its centre, measured from the left
/// edge of the bar, and how much of it the block covers, from just above
/// 0 to 1.
typedef DotColumn = ({double x, double coverage});

/// Geometry of the dot-matrix highlight in the navigation bar.
///
/// The dots sit on one fixed grid across the whole bar, like the pixels of
/// a dot-matrix display. The block is a window onto that grid: dots inside
/// it are lit, dots outside are off. As the block slides, the dots ahead
/// light up and the dots behind go out, instead of the dots sliding along.
///
/// The grid has an even number of columns per item, so a resting block is
/// exactly [Sizes.navigationDots] whole columns centred on its item. The
/// column pitch is stretched slightly from [Sizes.navigationDotPitch] to
/// make this fit the width of the bar.
///
/// All x values are measured from the left edge of the bar, whatever the
/// text direction.
@immutable
class DotBlockGeometry {
  factory DotBlockGeometry({
    required double barWidth,
    required double barHeight,
    required int itemCount,
  }) {
    final itemWidth = barWidth / itemCount;
    final pairs = (itemWidth / Sizes.navigationDotPitch / 2).round();
    final columnsPerItem = math.max(Sizes.navigationDots, 2 * pairs);
    return DotBlockGeometry._(
      barWidth: barWidth,
      barHeight: barHeight,
      itemCount: itemCount,
      columnsPerItem: columnsPerItem,
    );
  }

  const DotBlockGeometry._({
    required this.barWidth,
    required this.barHeight,
    required this.itemCount,
    required this.columnsPerItem,
  });

  final double barWidth;
  final double barHeight;
  final int itemCount;

  /// Grid columns under each item. Always even, so each item's centre
  /// falls between two columns.
  final int columnsPerItem;

  double get itemWidth => barWidth / itemCount;

  /// Horizontal distance between dot centres.
  double get pitchX => itemWidth / columnsPerItem;

  /// Vertical distance between dot centres.
  double get pitchY => Sizes.navigationDotPitch;

  /// Size of the block at rest.
  Size get restSize =>
      Size(Sizes.navigationDots * pitchX, Sizes.navigationDots * pitchY);

  /// Diameter of a fully lit dot.
  double get dotDiameter => Sizes.navigationDotFill * math.min(pitchX, pitchY);

  /// Centre of the item at [position], in item units (0 is the first item,
  /// fractions are between items).
  double centreX(double position, TextDirection direction) {
    final fromStart = (position + 0.5) * itemWidth;
    return direction == TextDirection.rtl ? barWidth - fromStart : fromStart;
  }

  /// The block centred at [centreX], widened by [stretch] on the [leading]
  /// side (negative: left, positive: right, zero: neither), and kept inside
  /// the bar.
  Rect block({
    required double centreX,
    double stretch = 0,
    double leading = 0,
  }) {
    final half = restSize.width / 2;
    final left = centreX - half - (leading < 0 ? stretch : 0);
    final right = centreX + half + (leading > 0 ? stretch : 0);
    final top = (barHeight - restSize.height) / 2;
    return Rect.fromLTRB(
      left.clamp(0, barWidth),
      top,
      right.clamp(0, barWidth),
      top + restSize.height,
    );
  }

  /// The grid columns that [block] lights, from left to right.
  List<DotColumn> columns(Rect block) {
    // Ignore slivers from rounding at the block's edges.
    const sliver = 1e-3;
    final first = math.max(0, (block.left / pitchX).floor());
    final last = math.min(
      itemCount * columnsPerItem - 1,
      (block.right / pitchX).ceil() - 1,
    );
    return [
      for (var k = first; k <= last; k++)
        if (_coverage(k, block) case final c when c > sliver)
          (x: (k + 0.5) * pitchX, coverage: c > 1 - sliver ? 1.0 : c),
    ];
  }

  double _coverage(int column, Rect block) {
    final start = math.max(block.left, column * pitchX);
    final end = math.min(block.right, (column + 1) * pitchX);
    return ((end - start) / pitchX).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) =>
      other is DotBlockGeometry &&
      other.barWidth == barWidth &&
      other.barHeight == barHeight &&
      other.itemCount == itemCount;

  @override
  int get hashCode => Object.hash(barWidth, barHeight, itemCount);
}

/// An icon the dots make room for: its centre, measured from the left
/// edge of the bar, and how strongly its dots shrink, from 0 (not at all)
/// to 1 (fully).
typedef DotIcon = ({double x, double weight});

/// Paints the lit dots of [block] in [color], in the block's own
/// coordinates.
///
/// Partly covered edge columns get smaller dots, by area, so the block
/// grows and shrinks smoothly. Dots under each of [icons], a square of
/// [Sizes.navigationIcon] around the icon, shrink toward
/// [Sizes.navigationDotUnderIcon] of their size by the icon's weight,
/// easing back to full size over one pitch, so the icon reads clearly
/// over a light dot field. The small dots stay with the icons, so a block
/// moving between icons is full.
///
/// All dots go into one path, drawn with a single call per frame.
class DotBlockPainter extends CustomPainter {
  DotBlockPainter({
    required this.geometry,
    required this.block,
    required this.icons,
    required this.color,
  });

  final DotBlockGeometry geometry;

  /// The block in bar coordinates, as from [DotBlockGeometry.block].
  final Rect block;

  /// Icons under the block, usually one, two while moving.
  final List<DotIcon> icons;
  final Color color;

  /// Size factor of a dot at [x], [y] (bar coordinates): the smallest
  /// over all [icons].
  double _iconFactor(double x, double y) {
    const half = Sizes.navigationIcon / 2;
    var factor = 1.0;
    for (final icon in icons) {
      final dx = (x - icon.x).abs() - half;
      final dy = (y - block.center.dy).abs() - half;
      // Distance outside the icon square, in pitches: 0 inside, 1 or
      // more fully outside.
      final outside = (math.max(dx, dy) / geometry.pitchX).clamp(0.0, 1.0);
      final t = outside * outside * (3 - 2 * outside);
      final shrink = (1 - Sizes.navigationDotUnderIcon) * (1 - t);
      factor = math.min(factor, 1 - shrink * icon.weight);
    }
    return factor;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final columns = geometry.columns(block);
    if (columns.isEmpty) return;
    final path = Path();
    for (final c in columns) {
      final edge = math.sqrt(c.coverage);
      for (var r = 0; r < Sizes.navigationDots; r++) {
        final y = block.top + (r + 0.5) * geometry.pitchY;
        final d = geometry.dotDiameter * edge * _iconFactor(c.x, y);
        path.addOval(
          Rect.fromCircle(
            center: Offset(c.x - block.left, y - block.top),
            radius: d / 2,
          ),
        );
      }
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(DotBlockPainter oldDelegate) =>
      oldDelegate.block != block ||
      !listEquals(oldDelegate.icons, icons) ||
      oldDelegate.color != color ||
      oldDelegate.geometry != geometry;
}
