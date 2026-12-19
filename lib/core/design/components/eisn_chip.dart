import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// A pill for filters and short choices. The selected chip is outlined in
/// the accent; the label stays in the foreground colour.
///
/// Pass [onSelected] to make it tappable. The hit area is at least
/// [Sizes.tapTarget] high even though the pill itself is lower.
class EisnChip extends StatelessWidget {
  const EisnChip({
    required this.label,
    this.selected = false,
    this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;

  /// Called with the new value. Null disables the chip.
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onSelected != null;
    final textStyle = theme.textTheme.bodyLarge!.copyWith(
      color: enabled ? scheme.onSurface : scheme.onSurfaceVariant,
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      excludeSemantics: true,
      label: label,
      onTap: enabled ? () => onSelected!(!selected) : null,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onSelected!(!selected);
              }
            : null,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: Motion.of(context, Motion.fast),
              curve: Motion.enter,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.m,
                vertical: Space.s,
              ),
              decoration: ShapeDecoration(
                color: selected ? scheme.outlineVariant : Colors.transparent,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected ? scheme.primary : scheme.outlineVariant,
                    width: selected ? Sizes.controlStroke : Sizes.hairline,
                  ),
                ),
              ),
              child: Text(label, style: textStyle),
            ),
          ),
        ),
      ),
    );
  }
}
