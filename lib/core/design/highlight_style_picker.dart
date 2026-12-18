import 'package:material_ui/material_ui.dart';

import 'nav_highlight_style.dart';
import 'tokens.dart';

/// Debug-only switch for the [NavHighlightStyle] of the navigation bar, so
/// the owner can try every candidate on the phone in one build.
///
/// Shown on the plan tab in debug builds only, above the number preview.
/// Delete it with the unused styles once one is picked.
///
/// The title and the style names are debug labels, not user-facing strings,
/// so they are not localized.
class HighlightStylePicker extends StatelessWidget {
  const HighlightStylePicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final NavHighlightStyle value;
  final ValueChanged<NavHighlightStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'highlight style',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: Space.s),
          SegmentedButton<NavHighlightStyle>(
            showSelectedIcon: false,
            segments: [
              for (final style in NavHighlightStyle.values)
                ButtonSegment(value: style, label: Text(style.label)),
            ],
            selected: {value},
            onSelectionChanged: (selection) => onChanged(selection.single),
          ),
        ],
      ),
    );
  }
}
