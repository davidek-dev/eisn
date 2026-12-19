import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import '../typography.dart';
import 'eisn_card.dart';

/// A big dot-matrix number with its unit and a label, for example
/// `4:15`, `/km`, `pace`.
///
/// Reads as one phrase for screen readers: "pace, 4:15 /km". The number
/// and unit wrap under each other when the text is scaled up.
class EisnMetricTile extends StatelessWidget {
  const EisnMetricTile({
    required this.value,
    required this.label,
    this.unit,
    super.key,
  });

  final String value;
  final String label;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numbers = NumberTheme.of(context);
    final unit = this.unit;
    final spoken = unit == null ? '$label, $value' : '$label, $value $unit';

    return EisnCard(
      child: Semantics(
        container: true,
        label: spoken,
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: Space.s,
              children: [
                Text(value, style: numbers.large),
                if (unit != null) Text(unit, style: numbers.small),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text(label, style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
