import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../glyphs.dart';
import '../icons.dart';
import '../motion.dart';
import '../tokens.dart';

/// The square of a checkbox, without hit area or semantics. [value] is
/// true (checked), false (empty) or null (mixed, drawn as a dash).
class EisnCheckMark extends StatelessWidget {
  const EisnCheckMark({required this.value, this.enabled = true, super.key});

  final bool? value;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filled = value ?? false;
    final edge = filled
        ? scheme.primary
        : (enabled ? scheme.onSurfaceVariant : scheme.outlineVariant);
    return AnimatedContainer(
      duration: Motion.of(context, Motion.fast),
      curve: Motion.enter,
      width: Sizes.checkbox,
      height: Sizes.checkbox,
      decoration: BoxDecoration(
        color: filled ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.xs),
        border: Border.all(color: edge, width: Sizes.controlStroke),
      ),
      child: value == false
          ? null
          : EisnIcon(
              value == null ? EisnGlyphs.minus : EisnGlyphs.check,
              color: value == null ? edge : scheme.onPrimary,
              size: Sizes.checkbox - Sizes.controlStroke * 2,
            ),
    );
  }
}

/// A standalone checkbox with an optional [label] to its right. The whole
/// row is the tap target (at least 48 dp). [value] null means mixed.
class EisnCheckbox extends StatelessWidget {
  const EisnCheckbox({
    required this.value,
    required this.onChanged,
    this.label,
    this.semanticLabel,
    super.key,
  });

  final bool? value;

  /// Called with the new value. Null disables the checkbox.
  final ValueChanged<bool>? onChanged;
  final String? label;

  /// Spoken label when there is no visible [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onChanged != null;
    final label = this.label;
    return Semantics(
      container: true,
      checked: value == true,
      mixed: value == null,
      enabled: enabled,
      label: label ?? semanticLabel,
      excludeSemantics: true,
      onTap: enabled ? () => onChanged!(value != true) : null,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                onChanged!(value != true);
              }
            : null,
        borderRadius: BorderRadius.circular(Radii.m),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: Sizes.tapTarget,
            minWidth: Sizes.tapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.all(Space.s),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                EisnCheckMark(value: value, enabled: enabled),
                if (label != null) ...[
                  const SizedBox(width: Space.m),
                  Flexible(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        color: enabled
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
