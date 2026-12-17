import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'tokens.dart';

/// One destination of [EisnNavigationBar].
@immutable
class EisnNavigationItem {
  const EisnNavigationItem({required this.icon, required this.label});

  /// Outlined icon. Muted when inactive; drawn on the accent pill when
  /// active.
  final IconData icon;

  /// Read by screen readers and shown as a tooltip; never drawn in the bar.
  final String label;
}

/// Icon-only bottom navigation with a sliding accent pill.
///
/// A rounded pill in the accent colour sits behind the active icon. On a
/// new selection it slides to the next item on a spring, stretching toward
/// where it is going and settling back with a slight overshoot, while the
/// new icon pops and returns to rest. Icons take the on-accent colour as
/// the pill covers them. No ink ripple. Taps give a light impact. With
/// reduced motion the pill jumps without stretch, spring or pop.
class EisnNavigationBar extends StatefulWidget {
  const EisnNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Finds the accent pill in tests.
  static const Key pillKey = ValueKey('eisn-navigation-pill');

  final List<EisnNavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<EisnNavigationBar> createState() => _EisnNavigationBarState();
}

class _EisnNavigationBarState extends State<EisnNavigationBar>
    with SingleTickerProviderStateMixin {
  /// Pill position in item units: 0 is the centre of the first item.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  /// Where the current move started, in item units.
  late double _from = widget.selectedIndex.toDouble();

  @override
  void didUpdateWidget(EisnNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex == oldWidget.selectedIndex) return;

    final target = widget.selectedIndex.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _from = target;
      _position.value = target;
      return;
    }
    _from = _position.value;
    unawaited(
      _position.animateWith(
        SpringSimulation(
          Motion.navigationSpring,
          _position.value,
          target,
          _position.velocity,
          snapToEnd: true,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _select(int index) {
    unawaited(HapticFeedback.lightImpact());
    widget.onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: Sizes.navigationBar,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / widget.items.length;
              return AnimatedBuilder(
                animation: _position,
                builder: (context, _) {
                  final motion = _PillMotion(
                    position: reduceMotion
                        ? widget.selectedIndex.toDouble()
                        : _position.value,
                    from: reduceMotion
                        ? widget.selectedIndex.toDouble()
                        : _from,
                    to: widget.selectedIndex.toDouble(),
                  );
                  return Stack(
                    children: [
                      _Pill(
                        motion: motion,
                        itemWidth: itemWidth,
                        color: theme.colorScheme.primary,
                      ),
                      Row(
                        children: [
                          for (final (i, item) in widget.items.indexed)
                            Expanded(
                              child: _NavigationButton(
                                item: item,
                                selected: i == widget.selectedIndex,
                                scale: i == widget.selectedIndex
                                    ? motion.iconScale
                                    : 1,
                                color: Color.lerp(
                                  theme.colorScheme.onSurfaceVariant,
                                  theme.colorScheme.onPrimary,
                                  motion.coverage(i),
                                )!,
                                onTap: () => _select(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Derives every animated value from the single spring position, so the
/// slide, stretch, pop and colour stay in step.
class _PillMotion {
  const _PillMotion({
    required this.position,
    required this.from,
    required this.to,
  });

  /// Current pill centre, in item units.
  final double position;
  final double from;
  final double to;

  /// 0 at the start of a move, 1 on arrival. Clamped, so the overshoot of
  /// the spring neither stretches nor pops.
  double get progress =>
      to == from ? 1 : ((position - from) / (to - from)).clamp(0.0, 1.0);

  /// Rises from 0 to 1 halfway through the move and back to 0.
  double get _swell => math.sin(math.pi * progress);

  /// -1 when moving toward the start edge, 1 toward the end edge.
  double get direction => (to - from).sign;

  double get stretch => Sizes.navigationPillWidth * Motion.pillStretch * _swell;

  double get iconScale => 1 + (Motion.iconPop - 1) * _swell;

  /// How far the pill covers item [index], from 0 (not at all) to 1.
  double coverage(int index) => (1 - (position - index).abs()).clamp(0.0, 1.0);
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.motion,
    required this.itemWidth,
    required this.color,
  });

  final _PillMotion motion;
  final double itemWidth;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final centre = (motion.position + 0.5) * itemWidth;
    final stretch = motion.stretch;
    // The extra width goes on the leading side, so the pill reaches ahead.
    final start =
        centre -
        Sizes.navigationPillWidth / 2 -
        (motion.direction < 0 ? stretch : 0);

    return PositionedDirectional(
      start: start,
      top: (Sizes.navigationBar - Sizes.navigationPillHeight) / 2,
      width: Sizes.navigationPillWidth + stretch,
      height: Sizes.navigationPillHeight,
      child: IgnorePointer(
        child: DecoratedBox(
          key: EisnNavigationBar.pillKey,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(Radii.pill),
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
    required this.scale,
    required this.color,
    required this.onTap,
  });

  final EisnNavigationItem item;
  final bool selected;
  final double scale;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
            child: Transform.scale(
              scale: scale,
              child: Icon(item.icon, size: Sizes.navigationIcon, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
