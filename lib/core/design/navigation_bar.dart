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
///
/// Screen readers hear the label, the selected state and the tab position.
/// With a keyboard or D-pad, Tab moves focus, Enter or Space selects, and
/// the focused item shows an outline ring in the foreground colour.
class EisnNavigationBar extends StatefulWidget {
  const EisnNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Finds the accent pill in tests.
  static const Key pillKey = ValueKey('eisn-navigation-pill');

  /// Finds the keyboard focus ring in tests.
  static const Key focusRingKey = ValueKey('eisn-navigation-focus-ring');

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

  @override
  void didUpdateWidget(EisnNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex == oldWidget.selectedIndex) return;

    final target = widget.selectedIndex.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = target;
      return;
    }
    // Starting from the current velocity keeps a re-tap mid-move smooth.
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
                  final motion = reduceMotion
                      ? _PillMotion(
                          position: widget.selectedIndex.toDouble(),
                          velocity: 0,
                        )
                      : _PillMotion(
                          position: _position.value,
                          velocity: _position.velocity,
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
                                hint: MaterialLocalizations.of(context)
                                    .tabLabel(
                                      tabIndex: i + 1,
                                      tabCount: widget.items.length,
                                    ),
                                selected: i == widget.selectedIndex,
                                scale: i == widget.selectedIndex
                                    ? motion.iconScale(i)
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

/// Derives every animated value from the single spring, so the slide,
/// stretch, pop and colour stay in step. Position and velocity are both
/// continuous when the target changes mid-move, so nothing jumps.
class _PillMotion {
  const _PillMotion({required this.position, required this.velocity});

  /// Current pill centre, in item units.
  final double position;

  /// Speed of the pill centre, in items per second.
  final double velocity;

  /// -1 when moving toward the start edge, 1 toward the end edge.
  double get direction => velocity.sign;

  /// Extra width, growing with speed up to [Motion.pillStretch] of the
  /// rest width, and gone when the pill is still.
  double get stretch =>
      Sizes.navigationPillWidth *
      Motion.pillStretch *
      math.min(1, velocity.abs() / Motion.pillStretchVelocity);

  /// How far the pill covers item [index], from 0 (not at all) to 1.
  double coverage(int index) => (1 - (position - index).abs()).clamp(0.0, 1.0);

  /// Scale of item [index] if it is the selected one: pops to
  /// [Motion.iconPop] as the pill slides onto it and is back at 1 when the
  /// pill is centred.
  double iconScale(int index) =>
      1 + (Motion.iconPop - 1) * math.sin(math.pi * coverage(index));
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

class _NavigationButton extends StatefulWidget {
  const _NavigationButton({
    required this.item,
    required this.hint,
    required this.selected,
    required this.scale,
    required this.color,
    required this.onTap,
  });

  final EisnNavigationItem item;

  /// Position for screen readers, such as "Tab 2 of 5".
  final String hint;
  final bool selected;
  final double scale;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_NavigationButton> createState() => _NavigationButtonState();
}

class _NavigationButtonState extends State<_NavigationButton> {
  bool _showFocus = false;

  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (_) {
        widget.onTap();
        return null;
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      button: true,
      selected: widget.selected,
      inMutuallyExclusiveGroup: true,
      label: widget.item.label,
      hint: widget.hint,
      child: Tooltip(
        message: widget.item.label,
        excludeFromSemantics: true,
        child: FocusableActionDetector(
          actions: _actions,
          onShowFocusHighlight: (show) => setState(() => _showFocus = show),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_showFocus)
                    SizedBox(
                      width: Sizes.navigationPillWidth + 2 * Space.xxs,
                      height: Sizes.navigationPillHeight + 2 * Space.xxs,
                      child: DecoratedBox(
                        key: EisnNavigationBar.focusRingKey,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: scheme.onSurface,
                            width: Sizes.focusOutline,
                          ),
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                      ),
                    ),
                  Transform.scale(
                    scale: widget.scale,
                    child: Icon(
                      widget.item.icon,
                      size: Sizes.navigationIcon,
                      color: widget.color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
