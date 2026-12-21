import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// A thin progress bar. [value] is 0 to 1; null shows nothing moving but a
/// full-width track, so use [EisnDotLoader] for unknown waits.
///
/// With [dottedRemainder] the part that is not done yet is drawn as dots
/// instead of a solid track, in the dot-matrix style of the brand.
class EisnLinearProgress extends StatelessWidget {
  const EisnLinearProgress({
    this.value = 0,
    this.dottedRemainder = false,
    this.semanticLabel,
    super.key,
  });

  final double value;
  final bool dottedRemainder;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.pill),
        child: SizedBox(
          height: Sizes.progressTrack,
          child: ColoredBox(
            color: dottedRemainder ? Colors.transparent : scheme.outlineVariant,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: clamped),
              duration: Motion.of(context, Motion.base),
              curve: Motion.enter,
              builder: (context, t, _) => Stack(
                fit: StackFit.expand,
                children: [
                  if (dottedRemainder)
                    CustomPaint(
                      painter: _RemainderDots(
                        fraction: t,
                        color: scheme.outlineVariant,
                        textDirection: Directionality.of(context),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: t,
                      child: ColoredBox(color: scheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints one dot per two track heights from the end of the filled part to
/// the end of the bar.
class _RemainderDots extends CustomPainter {
  const _RemainderDots({
    required this.fraction,
    required this.color,
    required this.textDirection,
  });

  final double fraction;
  final Color color;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.height;
    final pitch = d * 2;
    final paint = Paint()..color = color;
    final rtl = textDirection == TextDirection.rtl;
    final start = size.width * fraction + d;
    for (var x = start; x + d / 2 <= size.width; x += pitch) {
      final cx = rtl ? size.width - x : x;
      canvas.drawCircle(Offset(cx, d / 2), d / 2, paint);
    }
  }

  @override
  bool shouldRepaint(_RemainderDots old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.textDirection != textDirection;
}
