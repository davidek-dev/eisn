import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A short hint on long press, tap or hover, in inverted neutral colours.
/// The [message] is also the spoken label of [child] when it has none.
class EisnTooltip extends StatelessWidget {
  const EisnTooltip({required this.message, required this.child, super.key});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Tooltip(
      message: message,
      triggerMode: TooltipTriggerMode.tap,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.m,
        vertical: Space.s,
      ),
      decoration: BoxDecoration(
        color: scheme.onSurface,
        borderRadius: BorderRadius.circular(Radii.s),
      ),
      textStyle: theme.textTheme.labelSmall!.copyWith(color: scheme.surface),
      child: child,
    );
  }
}
