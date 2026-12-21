import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../tokens.dart';

/// A round icon-only button with a 48 dp target. [label] is required: it
/// is what screen readers say.
class EisnIconButton extends StatelessWidget {
  const EisnIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    super.key,
  });

  final EisnIconData icon;
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// The foreground colour when null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                onPressed!();
              }
            : null,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: Sizes.tapTarget,
          child: Center(
            child: EisnIcon(
              icon,
              color: enabled
                  ? (color ?? scheme.onSurface)
                  : scheme.onSurfaceVariant,
              size: Sizes.icon,
            ),
          ),
        ),
      ),
    );
  }
}
