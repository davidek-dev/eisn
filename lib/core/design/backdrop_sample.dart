import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Debug-only filler with strong shapes and numbers, so there is something
/// to scroll behind the frosted navigation bar and the blur can be judged
/// on the phone.
///
/// Shown at the bottom of the plan tab in debug builds only. Delete it with
/// the `HighlightStylePicker` once a highlight style is picked.
///
/// The samples are fixed test values, not user-facing strings, so they are
/// not localized.
class BackdropSample extends StatelessWidget {
  const BackdropSample({super.key});

  /// Rows of stripes and numbers.
  static const int rows = 12;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final numbers = NumberTheme.of(context);
    final stripes = [scheme.primary, scheme.onSurface, scheme.outlineVariant];

    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('backdrop', style: Theme.of(context).textTheme.labelSmall),
          for (var i = 0; i < rows; i++) ...[
            const SizedBox(height: Space.m),
            FractionallySizedBox(
              widthFactor: 0.3 + 0.7 * ((i * 5) % rows) / rows,
              child: SizedBox(
                height: Space.l,
                child: ColoredBox(color: stripes[i % stripes.length]),
              ),
            ),
            const SizedBox(height: Space.xs),
            Text('${i + 4}:${15 + i * 3} /km', style: numbers.large),
          ],
        ],
      ),
    );
  }
}
