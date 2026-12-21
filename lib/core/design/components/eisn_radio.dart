import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// One option of a radio group: a ring with a dot, and a [label]. Pass the
/// same [groupValue] and [onChanged] to every option of the group. The
/// whole row is at least 48 dp. [leading] sits between the ring and the
/// label, for example a signal dot.
class EisnRadio<T> extends StatelessWidget {
  const EisnRadio({
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.label,
    this.leading,
    super.key,
  });

  final T value;
  final T? groupValue;

  /// Called with this option's value. Null disables the option.
  final ValueChanged<T>? onChanged;
  final String label;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = value == groupValue;
    final enabled = onChanged != null;

    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? () => onChanged!(value) : null,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onChanged!(value);
              }
            : null,
        borderRadius: BorderRadius.circular(Radii.m),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Padding(
            padding: const EdgeInsets.all(Space.s),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: Motion.of(context, Motion.fast),
                  curve: Motion.enter,
                  width: Sizes.checkbox,
                  height: Sizes.checkbox,
                  padding: const EdgeInsets.all(Space.xs),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : (enabled
                                ? scheme.onSurfaceVariant
                                : scheme.outlineVariant),
                      width: Sizes.controlStroke,
                    ),
                  ),
                  child: selected
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: Space.m),
                if (leading case final leading?) ...[
                  leading,
                  const SizedBox(width: Space.s),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge!.copyWith(
                      color: enabled
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
