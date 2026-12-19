import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// The one main action of a screen: filled with the accent, label in the
/// background colour of the mode. Use at most one per screen.
class EisnPrimaryButton extends StatelessWidget {
  const EisnPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return _EisnButton(
      label: label,
      onPressed: onPressed,
      fill: enabled ? scheme.primary : scheme.outlineVariant,
      foreground: enabled ? scheme.onPrimary : scheme.onSurfaceVariant,
      side: BorderSide.none,
    );
  }
}

/// Any other action: an outline in the dim colour, label in the
/// foreground colour.
class EisnSecondaryButton extends StatelessWidget {
  const EisnSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return _EisnButton(
      label: label,
      onPressed: onPressed,
      fill: Colors.transparent,
      foreground: enabled ? scheme.onSurface : scheme.onSurfaceVariant,
      side: BorderSide(
        color: scheme.outlineVariant,
        width: Sizes.controlStroke,
      ),
    );
  }
}

class _EisnButton extends StatelessWidget {
  const _EisnButton({
    required this.label,
    required this.onPressed,
    required this.fill,
    required this.foreground,
    required this.side,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color fill;
  final Color foreground;
  final BorderSide side;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(side: side);
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      label: label,
      onTap: onPressed,
      child: Material(
        color: fill,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: Sizes.tapTarget,
              minWidth: Sizes.tapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: Space.s,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge!.copyWith(color: foreground),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
