import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Debug-only sample of the [NumberTheme] styles, so the fonts can be
/// judged on a real device: the thin display face for the hero number
/// (about 72 dp) and the dot-matrix face for large and small numbers.
///
/// Shown at the bottom of the plan tab in debug builds only. EIS-6 replaces
/// it with the component gallery; delete it then.
///
/// The samples are fixed test values, not user-facing strings, so they are
/// not localized.
class NumberPreview extends StatelessWidget {
  const NumberPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final numbers = NumberTheme.of(context);

    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('4:15', style: numbers.display),
          Text('0123456789', style: numbers.display),
          const SizedBox(height: Space.m),
          Text('8 x 90 s', style: numbers.large),
          Text('0123456789', style: numbers.large),
          const SizedBox(height: Space.m),
          Text('4:15 /km', style: numbers.small),
          Text('32 min', style: numbers.small),
          Text('0123456789', style: numbers.small),
        ],
      ),
    );
  }
}
