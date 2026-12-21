import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';

/// A ring that empties or fills in step with a timer, with [child] in the
/// middle (the number).
///
/// While [running], the ring moves smoothly from [progress] to full over
/// [remaining], on its own animation, so a rebuild once a second does not
/// make it jump. Paused, or with [reduceMotion], it only shows [progress],
/// updated whenever the caller updates it. [restartKey] must change when
/// the step changes, restarts or resumes, so the animation starts again.
class GuidedTimerRing extends StatelessWidget {
  const GuidedTimerRing({
    required this.progress,
    required this.remaining,
    required this.running,
    required this.restartKey,
    required this.color,
    required this.size,
    this.reduceMotion = false,
    this.semanticLabel,
    this.child,
    super.key,
  });

  /// How far the step has run, 0 to 1.
  final double progress;
  final Duration remaining;
  final bool running;
  final Object restartKey;
  final Color color;
  final double size;
  final bool reduceMotion;
  final String? semanticLabel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.outlineVariant;
    final clamped = progress.clamp(0.0, 1.0);

    Widget ring(double value) => CustomPaint(
      size: Size.square(size),
      painter: _RingPainter(progress: value, track: track, color: color),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: child),
      ),
    );

    return Semantics(
      container: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: running && !reduceMotion && remaining > Duration.zero
          ? TweenAnimationBuilder<double>(
              key: ValueKey(restartKey),
              tween: Tween(begin: clamped, end: 1),
              duration: remaining,
              curve: Curves.linear,
              builder: (context, value, _) => ring(value),
            )
          : ring(clamped),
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
    final rect = (Offset.zero & size).deflate(Space.s / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Space.s
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    // The ring empties as the time runs out.
    final left = 1 - progress;
    if (left <= 0) return;
    paint.color = color;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * left, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.color != color;
}
