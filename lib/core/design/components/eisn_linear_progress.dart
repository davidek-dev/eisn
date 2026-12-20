import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// A thin progress bar. [value] is 0 to 1; null shows nothing moving but a
/// full-width track, so use [EisnDotLoader] for unknown waits.
class EisnLinearProgress extends StatelessWidget {
  const EisnLinearProgress({this.value = 0, this.semanticLabel, super.key});

  final double value;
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
            color: scheme.outlineVariant,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: clamped),
              duration: Motion.of(context, Motion.base),
              curve: Motion.enter,
              builder: (context, t, _) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: t,
                  child: ColoredBox(color: scheme.primary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
