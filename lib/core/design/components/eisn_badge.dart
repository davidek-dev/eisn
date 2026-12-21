import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A small pill with a short label or a count. [accent] fills it with the
/// accent: use it for the one thing that needs attention.
class EisnBadge extends StatelessWidget {
  const EisnBadge({required this.label, this.accent = false, super.key});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: accent ? scheme.primary : scheme.outlineVariant,
          shape: const StadiumBorder(),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: Space.l),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s,
              vertical: Space.xxs,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall!.copyWith(
                color: accent ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
