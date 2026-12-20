import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// An on/off switch with an optional [label] to its left, settings style.
/// The whole row is one toggle of at least 48 dp.
class EisnSwitch extends StatelessWidget {
  const EisnSwitch({
    required this.value,
    required this.onChanged,
    this.label,
    this.semanticLabel,
    super.key,
  });

  final bool value;

  /// Called with the new value. Null disables the switch.
  final ValueChanged<bool>? onChanged;
  final String? label;

  /// Spoken label when there is no visible [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onChanged != null;
    final label = this.label;
    const inset = (Sizes.switchHeight - Sizes.switchThumb) / 2;

    final toggle = AnimatedContainer(
      duration: Motion.of(context, Motion.fast),
      curve: Motion.enter,
      width: Sizes.switchWidth,
      height: Sizes.switchHeight,
      padding: const EdgeInsets.all(inset),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      decoration: ShapeDecoration(
        color: value && enabled ? scheme.primary : scheme.outlineVariant,
        shape: const StadiumBorder(),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: value && enabled ? scheme.onPrimary : scheme.onSurfaceVariant,
        ),
        child: const SizedBox.square(dimension: Sizes.switchThumb),
      ),
    );

    return Semantics(
      container: true,
      toggled: value,
      enabled: enabled,
      label: label ?? semanticLabel,
      excludeSemantics: true,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                onChanged!(!value);
              }
            : null,
        borderRadius: BorderRadius.circular(Radii.m),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s),
            child: Row(
              mainAxisSize: label == null ? MainAxisSize.min : MainAxisSize.max,
              children: [
                if (label != null) ...[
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
                  const SizedBox(width: Space.m),
                ],
                toggle,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
