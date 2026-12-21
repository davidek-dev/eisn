import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// A circular progress ring with an optional [child] in the middle, for
/// example the number it stands for. [value] is 0 to 1.
class EisnProgressRing extends StatelessWidget {
  const EisnProgressRing({
    required this.value,
    this.child,
    this.size = Sizes.ringSize,
    this.semanticLabel,
    super.key,
  });

  final double value;
  final Widget? child;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.0, 1.0);
    return Semantics(
      container: true,
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: clamped),
        duration: Motion.of(context, Motion.base),
        curve: Motion.enter,
        builder: (context, t, _) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(
            progress: t,
            track: scheme.outlineVariant,
            color: scheme.primary,
          ),
          child: SizedBox.square(
            dimension: size,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(Sizes.ringStroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Sizes.ringStroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    if (progress <= 0) return;
    paint.color = color;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.color != color;
}
