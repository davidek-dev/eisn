import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// Progress as a row of dots, in the dot-matrix style of the brand: the
/// first `value * count` dots are filled. [value] is 0 to 1.
///
/// Screen readers get the percentage; pass [semanticLabel] to name what
/// progresses.
class EisnDottedProgress extends StatelessWidget {
  const EisnDottedProgress({
    required this.value,
    this.count = 12,
    this.semanticLabel,
    super.key,
  });

  final double value;
  final int count;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.0, 1.0);
    final filled = (clamped * count).round();
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      excludeSemantics: true,
      child: Wrap(
        spacing: Space.xs,
        runSpacing: Space.xs,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: Motion.of(context, Motion.base),
              curve: Motion.enter,
              width: Sizes.progressDot,
              height: Sizes.progressDot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? scheme.onSurface : scheme.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}
