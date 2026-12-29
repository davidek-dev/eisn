import 'package:material_ui/material_ui.dart';

/// One dot of a picture, in the picture's own coordinates.
@immutable
class Dot {
  const Dot(this.x, this.y, this.r, this.color);

  final double x;
  final double y;
  final double r;
  final Color color;
}

/// Draws a picture made of dots, scaled to the space it gets.
///
/// [size] is the coordinate space of the dots. [label] describes the picture
/// for screen readers; without it the picture is decoration. [before] draws
/// something below the dots, such as a line.
class DotPicture extends StatelessWidget {
  const DotPicture({
    super.key,
    required this.size,
    required this.dots,
    this.label,
    this.before,
    this.child,
  });

  final Size size;
  final List<Dot> dots;
  final String? label;
  final void Function(Canvas canvas)? before;

  /// Centred on the picture, for a number inside a ring.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final picture = FittedBox(
      child: SizedBox.fromSize(
        size: size,
        child: CustomPaint(
          painter: _DotPainter(dots, before),
          child: child == null ? null : Center(child: child),
        ),
      ),
    );
    final label = this.label;
    return label == null
        ? ExcludeSemantics(child: picture)
        : Semantics(
            image: true,
            label: label,
            excludeSemantics: true,
            child: picture,
          );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.dots, this.before);

  final List<Dot> dots;
  final void Function(Canvas canvas)? before;

  @override
  void paint(Canvas canvas, Size size) {
    before?.call(canvas);
    final paint = Paint()..isAntiAlias = true;
    for (final d in dots) {
      if (d.r <= 0) continue;
      paint.color = d.color;
      canvas.drawCircle(Offset(d.x, d.y), d.r, paint);
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      !identical(old.dots, dots) || !identical(old.before, before);
}

/// A soft line through [points], flat where it passes each of them.
Path softLine(List<Offset> points) {
  final path = Path();
  for (final (i, p) in points.indexed) {
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
      continue;
    }
    final a = points[i - 1];
    final mid = (a.dx + p.dx) / 2;
    path.cubicTo(mid, a.dy, mid, p.dy, p.dx, p.dy);
  }
  return path;
}

/// Turns taps and drags on a picture into a position from 0 to 1.
class DragAcross extends StatelessWidget {
  const DragAcross({
    super.key,
    required this.child,
    required this.onMoved,
    required this.label,
    required this.value,
    this.steps = 10,
    this.position = 0,
  });

  final Widget child;

  /// Called with the position across the width, 0 at the left edge.
  final ValueChanged<double> onMoved;

  /// What is being chosen, and the current [value], for screen readers.
  final String label;
  final String value;

  /// How many steps a screen reader needs from one end to the other.
  final int steps;
  final double position;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      void at(Offset p) => onMoved((p.dx / box.maxWidth).clamp(0.0, 1.0));
      return Semantics(
        slider: true,
        label: label,
        value: value,
        increasedValue: value,
        decreasedValue: value,
        onIncrease: () => onMoved((position + 1 / steps).clamp(0.0, 1.0)),
        onDecrease: () => onMoved((position - 1 / steps).clamp(0.0, 1.0)),
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => at(d.localPosition),
          onHorizontalDragStart: (d) => at(d.localPosition),
          onHorizontalDragUpdate: (d) => at(d.localPosition),
          child: child,
        ),
      );
    },
  );
}
