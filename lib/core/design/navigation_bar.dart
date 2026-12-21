import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'motion.dart';
import 'nav_glass.dart';
import 'tokens.dart';

/// One destination of [EisnNavigationBar].
@immutable
class EisnNavigationItem {
  const EisnNavigationItem({required this.icon, required this.label});

  /// Outlined icon. Muted when inactive; accent inside the lens when
  /// active.
  final EisnIconData icon;

  /// Read by screen readers and shown as a tooltip; never drawn in the bar.
  final String label;
}

/// Icon-only bottom navigation on floating frosted glass, with a brighter
/// glass lens behind the selected tab that springs between items.
///
/// The bar floats above the gesture area, inset from the screen edges, so
/// content scrolls behind it (use `Scaffold.extendBody`). The selected
/// icon turns accent; the others stay muted.
///
/// On a new selection the lens slides to the next item on a spring,
/// stretching toward where it is going and settling back with a slight
/// overshoot, while the new icon pops and returns to rest. No ink ripple.
/// Taps give a light impact. With reduced motion the lens jumps without
/// stretch, spring or pop and fades in quickly.
///
/// Screen readers hear the label, the selected state and the tab position.
/// With a keyboard or D-pad, Tab moves focus, Enter or Space selects, and
/// the focused item shows an outline ring in the foreground colour around
/// the lens.
class EisnNavigationBar extends StatefulWidget {
  const EisnNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Finds the lens layer in tests.
  static const Key highlightKey = ValueKey('eisn-navigation-highlight');

  /// Finds the keyboard focus ring in tests.
  static const Key focusRingKey = ValueKey('eisn-navigation-focus-ring');

  final List<EisnNavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<EisnNavigationBar> createState() => _EisnNavigationBarState();
}

class _EisnNavigationBarState extends State<EisnNavigationBar>
    with TickerProviderStateMixin {
  /// Lens position in item units: 0 is the centre of the first item.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  /// Opacity of the lens; runs from 0 after a reduced-motion jump.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: Motion.fast,
    value: 1,
  );

  late final NavMotion _motion = NavMotion(position: _position, fade: _fade);

  @override
  void didUpdateWidget(EisnNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex == oldWidget.selectedIndex) return;

    final target = widget.selectedIndex.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = target;
      // A short fade, not a slide: reduced motion still allows opacity.
      unawaited(_fade.forward(from: 0));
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
    _motion.dispose();
    _position.dispose();
    _fade.dispose();
    super.dispose();
  }

  void _select(int index) {
    unawaited(HapticFeedback.lightImpact());
    widget.onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context);
    final colors = GlassColors.of(theme.brightness);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
      child: SizedBox(
        height: Sizes.navigationBar,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, Sizes.navigationBar);
            final painter = GlassLensPainter(
              motion: _motion,
              itemCount: widget.items.length,
              direction: direction,
              accent: scheme.primary,
              colors: colors,
            );
            final rest = painter.restSize(size);
            return GlassBar(
              radius: Sizes.navigationBar / 2,
              colors: colors,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: EisnNavigationBar.highlightKey,
                        painter: painter,
                      ),
                    ),
                  ),
                  // Icons repaint every spring frame; keep that off the
                  // glass and the content behind it.
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _position,
                      builder: (context, _) {
                        final motion = _HighlightMotion(
                          reduceMotion
                              ? widget.selectedIndex.toDouble()
                              : _position.value,
                        );
                        return Row(
                          children: [
                            for (final (i, item) in widget.items.indexed)
                              Expanded(
                                child: _NavigationButton(
                                  item: item,
                                  ringSize: rest,
                                  ringRadius: painter.ringRadius,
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
                                    scheme.onSurfaceVariant,
                                    i == widget.selectedIndex
                                        ? scheme.primary
                                        : scheme.onSurface,
                                    motion.coverage(i),
                                  )!,
                                  onTap: () => _select(i),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Derives the icon pop and colour from the spring's position, so they
/// stay in step with the lens.
extension type const _HighlightMotion(double position) {
  /// How far the lens covers item [index], from 0 (not at all) to 1.
  double coverage(int index) => (1 - (position - index).abs()).clamp(0.0, 1.0);

  /// Scale of item [index] if it is the selected one: pops to
  /// [Motion.iconPop] as the lens slides onto it and is back at 1 when the
  /// lens is centred.
  double iconScale(int index) =>
      1 + (Motion.iconPop - 1) * math.sin(math.pi * coverage(index));
}

class _NavigationButton extends StatefulWidget {
  const _NavigationButton({
    required this.item,
    required this.ringSize,
    required this.ringRadius,
    required this.hint,
    required this.selected,
    required this.scale,
    required this.color,
    required this.onTap,
  });

  final EisnNavigationItem item;

  /// Size of the resting lens, which the focus ring surrounds.
  final Size ringSize;

  /// Corner radius of the resting lens.
  final double ringRadius;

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
                    SizedBox.fromSize(
                      // One [Space.xxs] outside the lens.
                      size:
                          widget.ringSize +
                          const Offset(2 * Space.xxs, 2 * Space.xxs),
                      child: DecoratedBox(
                        key: EisnNavigationBar.focusRingKey,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: scheme.onSurface,
                            width: Sizes.focusOutline,
                          ),
                          borderRadius: BorderRadius.circular(
                            widget.ringRadius,
                          ),
                        ),
                      ),
                    ),
                  Transform.scale(
                    scale: widget.scale,
                    child: EisnIcon(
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
