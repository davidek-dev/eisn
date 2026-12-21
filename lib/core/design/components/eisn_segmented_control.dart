import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// One segment of an [EisnSegmentedControl].
@immutable
class EisnSegment<T> {
  const EisnSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// Two to four mutually exclusive options in one outlined pill. The
/// selected segment is inverted: foreground fill, background text. Keep
/// labels short; for longer ones use [EisnRadio].
class EisnSegmentedControl<T> extends StatelessWidget {
  const EisnSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<EisnSegment<T>> segments;
  final T selected;

  /// Null disables the control.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: BorderSide(color: scheme.outlineVariant, width: Sizes.hairline),
        ),
      ),
      child: Row(
        children: [
          for (final segment in segments)
            Expanded(
              child: _Segment(
                label: segment.label,
                selected: segment.value == selected,
                onTap: onChanged == null
                    ? null
                    : () => onChanged!(segment.value),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap!();
              }
            : null,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Padding(
            padding: const EdgeInsets.all(Space.xxs),
            child: AnimatedContainer(
              duration: Motion.of(context, Motion.fast),
              curve: Motion.enter,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.m,
                vertical: Space.s,
              ),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: selected ? scheme.onSurface : Colors.transparent,
                shape: const StadiumBorder(),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge!.copyWith(
                  color: selected
                      ? scheme.surface
                      : (enabled ? scheme.onSurface : scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
