import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';
import '../../design/typography.dart';

/// Size of a [LiveNumber].
enum LiveNumberSize {
  /// The number the runner reads first: a large dot-matrix number.
  hero,

  /// A secondary number next to others, for example pace or distance.
  large,
}

/// A big dot-matrix number with an optional unit and a label, built to be
/// read at a glance, one-handed and in sunlight.
///
/// Shared by the live run screen and the guided training screen so both
/// show their numbers the same way. The number scales down to fit its
/// width instead of clipping or wrapping, so it survives the largest font
/// size. Digits of the dot-matrix face share one width, so the number does
/// not jitter while it counts.
///
/// Reads as one phrase for screen readers: "pace, 5:42 per kilometre". Pass
/// [semanticLabel] when the visual text alone is not a good phrase.
class LiveNumber extends StatelessWidget {
  const LiveNumber({
    required this.value,
    required this.label,
    this.unit,
    this.size = LiveNumberSize.large,
    this.semanticLabel,
    this.alignment = CrossAxisAlignment.start,
    super.key,
  });

  final String value;
  final String label;

  /// Short unit shown small after the number, for example `km`.
  final String? unit;
  final LiveNumberSize size;

  /// Spoken instead of "[label], [value] [unit]".
  final String? semanticLabel;

  /// Horizontal alignment of number and label.
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numbers = NumberTheme.of(context);
    final color = theme.colorScheme.onSurface;
    final style = switch (size) {
      LiveNumberSize.hero => DotMatrix.style(
        fontSize: TypeScale.displayNumber,
        weight: DotMatrix.largeWeight,
        color: color,
      ),
      LiveNumberSize.large => numbers.large,
    };
    final unit = this.unit;
    final spoken = semanticLabel ?? [label, value, ?unit].join(', ');

    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: switch (alignment) {
              CrossAxisAlignment.center => Alignment.center,
              CrossAxisAlignment.end => Alignment.centerRight,
              _ => Alignment.centerLeft,
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: style, maxLines: 1, softWrap: false),
                if (unit != null) ...[
                  const SizedBox(width: Space.s),
                  Text(unit, style: numbers.small),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
