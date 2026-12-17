import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'tokens.dart';

/// One destination of [EisnNavigationBar].
@immutable
class EisnNavigationItem {
  const EisnNavigationItem({required this.icon, required this.label});

  /// Outlined icon. The active item is tinted with the accent, not filled.
  final IconData icon;

  /// Read by screen readers and shown as a tooltip; never drawn in the bar.
  final String label;
}

/// Icon-only bottom navigation with a soft selection animation.
///
/// No ink ripple or highlight. The selected icon scales up slightly and
/// fades to the accent, and a thin accent line slides under it. Taps give a
/// selection click. With reduced motion everything changes instantly.
class EisnNavigationBar extends StatelessWidget {
  const EisnNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Finds the accent line in tests.
  static const Key indicatorKey = ValueKey('eisn-navigation-indicator');

  final List<EisnNavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = Motion.of(context, Motion.base);

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: Sizes.navigationBar,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / items.length;
              return Stack(
                children: [
                  Row(
                    children: [
                      for (final (i, item) in items.indexed)
                        Expanded(
                          child: _NavigationButton(
                            item: item,
                            selected: i == selectedIndex,
                            duration: duration,
                            onTap: () {
                              unawaited(HapticFeedback.selectionClick());
                              onSelected(i);
                            },
                          ),
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    duration: duration,
                    curve: Motion.move,
                    left:
                        itemWidth * selectedIndex +
                        (itemWidth - Sizes.navigationIndicatorWidth) / 2,
                    top:
                        Sizes.navigationBar / 2 +
                        Sizes.icon * Motion.selectedIconScale / 2 +
                        Space.xs,
                    child: IgnorePointer(
                      child: SizedBox(
                        key: indicatorKey,
                        width: Sizes.navigationIndicatorWidth,
                        height: Sizes.navigationIndicatorHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.item,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final EisnNavigationItem item;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: item.label,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: AnimatedScale(
              scale: selected ? Motion.selectedIconScale : 1,
              duration: duration,
              curve: Motion.enter,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(
                  end: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
                duration: duration,
                curve: Motion.enter,
                builder: (context, color, _) =>
                    Icon(item.icon, size: Sizes.icon, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
