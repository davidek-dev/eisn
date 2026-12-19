import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Debug-only sample of the accent in use, so palettes can be judged on
/// more than the wordmark dot and the navigation icon.
///
/// Shows a filled button with a label on the accent, a progress bar, a
/// selected and an unselected pill, a switch, an accent number and a
/// link-style text, all drawn from the ambient theme. The palette picker
/// shows it inside the chosen row, right where it was tapped.
///
/// The labels are sample values, not user-facing strings, so they are not
/// localized. Delete it with the picker once a palette is picked.
class PaletteSample extends StatelessWidget {
  const PaletteSample({super.key});

  /// Share of the sample progress bar that is filled.
  static const double _progress = 0.62;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final numbers = NumberTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('5:12', style: numbers.large.copyWith(color: scheme.primary)),
            const SizedBox(width: Space.xs),
            Text('/km', style: text.bodyMedium),
            const Spacer(),
            Switch(value: true, onChanged: (_) {}),
          ],
        ),
        const SizedBox(height: Space.s),
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.pill),
          child: LinearProgressIndicator(
            value: _progress,
            minHeight: Space.xs,
            color: scheme.primary,
            backgroundColor: scheme.outlineVariant,
          ),
        ),
        const SizedBox(height: Space.m),
        const Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            _Pill(label: 'easy', selected: true),
            _Pill(label: 'tempo', selected: false),
            _Pill(label: 'long', selected: false),
          ],
        ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            FilledButton(
              onPressed: () {},
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
              ),
              child: const Text('start run'),
            ),
            const SizedBox(width: Space.m),
            Text(
              'see the plan',
              style: text.bodyLarge?.copyWith(color: scheme.primary),
            ),
          ],
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.m,
        vertical: Space.xs,
      ),
      decoration: BoxDecoration(
        color: selected ? scheme.primary : null,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: Sizes.hairline,
        ),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
