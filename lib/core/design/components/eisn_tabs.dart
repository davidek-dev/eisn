import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../nav_glass.dart';
import '../tokens.dart';

/// Top tabs in frosted glass, in the style of the navigation bar: the
/// selected tab sits on a lens. Controlled by [selectedIndex]; the
/// content below is the caller's. Keep to two to four short labels.
class EisnTabs extends StatelessWidget {
  const EisnTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static final ImageFilter _blur = ImageFilter.blur(
    sigmaX: Glass.blur,
    sigmaY: Glass.blur,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassColors.of(theme.brightness);
    final radius = BorderRadius.circular(Radii.pill);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: _blur,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: glass.fill,
            shape: StadiumBorder(
              side: BorderSide(color: glass.edgeLow, width: Sizes.hairline),
            ),
          ),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: _Tab(
                    label: labels[i],
                    selected: i == selectedIndex,
                    lens: glass.lens,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(i);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.lens,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color lens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Padding(
            padding: const EdgeInsets.all(Space.xxs),
            child: AnimatedContainer(
              duration: Motion.of(context, Motion.fast),
              curve: Motion.enter,
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: selected ? lens : Colors.transparent,
                shape: const StadiumBorder(),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge!.copyWith(
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
