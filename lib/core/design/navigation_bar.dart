import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dot_block.dart';
import 'icons.dart';
import 'motion.dart';
import 'nav_glass.dart';
import 'nav_highlight_style.dart';
import 'tokens.dart';

/// One destination of [EisnNavigationBar].
@immutable
class EisnNavigationItem {
  const EisnNavigationItem({required this.icon, required this.label});

  /// Outlined icon. Muted when inactive; drawn inside the highlight when
  /// active.
  final EisnIconData icon;

  /// Read by screen readers and shown as a tooltip; never drawn in the bar.
  final String label;
}

/// Icon-only bottom navigation with a selected-tab highlight that springs
/// between items.
///
/// The [style] picks how the selected tab is marked (see
/// [NavHighlightStyle]). Glass styles float the bar as frosted glass above
/// the gesture area, inset from the screen edges, so content scrolls
/// behind it (use `Scaffold.extendBody`). [NavHighlightStyle.dotMatrix]
/// keeps the flat bar with the dot-matrix block (see [DotBlockGeometry]).
///
/// On a new selection the highlight slides to the next item on a spring,
/// stretching toward where it is going and settling back with a slight
/// overshoot, while the new icon pops and returns to rest. No ink ripple.
/// Taps give a light impact. With reduced motion the highlight jumps
/// without stretch, spring or pop, and glass styles fade it in quickly.
///
/// Screen readers hear the label, the selected state and the tab position.
/// With a keyboard or D-pad, Tab moves focus, Enter or Space selects, and
/// the focused item shows an outline ring in the foreground colour around
/// the highlight.
class EisnNavigationBar extends StatefulWidget {
  const EisnNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.style = NavHighlightStyle.glass,
    super.key,
  });

  /// Finds the highlight in tests: the dot block, or the indicator layer
  /// of a glass style.
  static const Key highlightKey = ValueKey('eisn-navigation-highlight');

  /// Finds the keyboard focus ring in tests.
  static const Key focusRingKey = ValueKey('eisn-navigation-focus-ring');

  final List<EisnNavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final NavHighlightStyle style;

  @override
  State<EisnNavigationBar> createState() => _EisnNavigationBarState();
}

class _EisnNavigationBarState extends State<EisnNavigationBar>
    with TickerProviderStateMixin {
  /// Highlight position in item units: 0 is the centre of the first item.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  /// Opacity of a glass indicator; runs from 0 after a reduced-motion jump.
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

  _HighlightMotion _currentMotion({
    required bool reduceMotion,
    required double restWidth,
    required double itemWidth,
  }) => _HighlightMotion(
    position: reduceMotion ? widget.selectedIndex.toDouble() : _position.value,
    velocity: reduceMotion ? 0 : _position.velocity,
    restWidth: restWidth,
    itemWidth: itemWidth,
  );

  Widget _buttons({
    required _HighlightMotion motion,
    required Color Function(int index) color,
    required Size ringSize,
    required double ringRadius,
    Color? Function(int index)? halo,
  }) {
    return Row(
      children: [
        for (final (i, item) in widget.items.indexed)
          Expanded(
            child: _NavigationButton(
              item: item,
              ringSize: ringSize,
              ringRadius: ringRadius,
              hint: MaterialLocalizations.of(
                context,
              ).tabLabel(tabIndex: i + 1, tabCount: widget.items.length),
              selected: i == widget.selectedIndex,
              scale: i == widget.selectedIndex ? motion.iconScale(i) : 1,
              color: color(i),
              halo: halo?.call(i),
              onTap: () => _select(i),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      widget.style.isGlass ? _buildGlass(context) : _buildMatrix(context);

  Widget _buildGlass(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context);
    final colors = GlassColors.of(theme.brightness);
    final style = widget.style;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
      child: SizedBox(
        height: Sizes.navigationBar,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, Sizes.navigationBar);
            final painter = NavIndicatorPainter.of(
              style,
              motion: _motion,
              itemCount: widget.items.length,
              direction: direction,
              accent: scheme.primary,
              colors: colors,
            );
            final rest = painter.restSize(size);
            final itemWidth = size.width / widget.items.length;
            return GlassBar(
              radius: style == NavHighlightStyle.backlit
                  ? Radii.l
                  : Sizes.navigationBar / 2,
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
                        final motion = _currentMotion(
                          reduceMotion: reduceMotion,
                          restWidth: rest.width,
                          itemWidth: itemWidth,
                        );
                        return _buttons(
                          motion: motion,
                          ringSize: rest,
                          ringRadius: painter.ringRadius,
                          color: (i) {
                            final cover = motion.coverage(i);
                            final selected =
                                i == widget.selectedIndex &&
                                style != NavHighlightStyle.dot;
                            return Color.lerp(
                              scheme.onSurfaceVariant,
                              selected ? scheme.primary : scheme.onSurface,
                              cover,
                            )!;
                          },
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

  Widget _buildMatrix(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context);
    final accent = theme.colorScheme.primary;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: Sizes.navigationBar,
          // The block and icons repaint every spring frame.
          child: RepaintBoundary(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final geometry = DotBlockGeometry(
                  barWidth: constraints.maxWidth,
                  barHeight: Sizes.navigationBar,
                  itemCount: widget.items.length,
                );
                return AnimatedBuilder(
                  animation: _position,
                  builder: (context, _) {
                    final motion = _currentMotion(
                      reduceMotion: reduceMotion,
                      restWidth: geometry.restSize.width,
                      itemWidth: geometry.itemWidth,
                    );
                    return Stack(
                      children: [
                        _Highlight(
                          motion: motion,
                          geometry: geometry,
                          direction: direction,
                          color: accent,
                        ),
                        _buttons(
                          motion: motion,
                          ringSize: geometry.restSize,
                          ringRadius: Radii.s,
                          color: (i) => Color.lerp(
                            theme.colorScheme.onSurfaceVariant,
                            theme.scaffoldBackgroundColor,
                            motion.overlap(i),
                          )!,
                          halo: (i) => motion.overlap(i) > 0
                              ? accent.withValues(
                                  alpha: accent.a * motion.overlap(i),
                                )
                              : null,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Derives every animated value from the single spring, so the slide,
/// stretch, pop and colour stay in step. Position and velocity are both
/// continuous when the target changes mid-move, so nothing jumps.
class _HighlightMotion {
  const _HighlightMotion({
    required this.position,
    required this.velocity,
    required this.restWidth,
    required this.itemWidth,
  });

  /// Current highlight centre, in item units.
  final double position;

  /// Speed of the highlight centre, in items per second.
  final double velocity;

  /// Width of the highlight when it is still.
  final double restWidth;

  /// Width of one item, to turn item units into the block's size.
  final double itemWidth;

  /// -1 when moving toward the start edge, 1 toward the end edge.
  double get direction => velocity.sign;

  /// Extra width, growing with speed up to [Motion.pillStretch] of the
  /// rest width, and gone when the highlight is still.
  double get stretch =>
      restWidth *
      Motion.pillStretch *
      math.min(1, velocity.abs() / Motion.pillStretchVelocity);

  /// How far the highlight covers item [index], from 0 (not at all) to 1.
  double coverage(int index) => (1 - (position - index).abs()).clamp(0.0, 1.0);

  /// How far the resting block covers the icon of item [index], from 0
  /// (the block's edge has not reached the icon) to 1 (centred on it).
  /// Sharper than [coverage], so icons next to the block stay muted until
  /// the dots actually reach them.
  double overlap(int index) {
    final reach = (restWidth + Sizes.navigationIcon) / 2;
    final distance = (position - index).abs() * itemWidth;
    return (1 - distance / reach).clamp(0.0, 1.0);
  }

  /// Scale of item [index] if it is the selected one: pops to
  /// [Motion.iconPop] as the highlight slides onto it and is back at 1 when
  /// the highlight is centred.
  double iconScale(int index) =>
      1 + (Motion.iconPop - 1) * math.sin(math.pi * coverage(index));
}

class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.motion,
    required this.geometry,
    required this.direction,
    required this.color,
  });

  final _HighlightMotion motion;
  final DotBlockGeometry geometry;
  final TextDirection direction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Velocity is in item units; turn it into a side of the screen so the
    // extra width reaches ahead in both text directions.
    final leading = direction == TextDirection.rtl
        ? -motion.direction
        : motion.direction;
    final centreX = geometry.centreX(motion.position, direction);
    final block = geometry.block(
      centreX: centreX,
      stretch: motion.stretch,
      leading: leading,
    );

    return Positioned.fromRect(
      rect: block,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            key: EisnNavigationBar.highlightKey,
            painter: DotBlockPainter(
              geometry: geometry,
              block: block,
              icons: [
                for (var i = 0; i < geometry.itemCount; i++)
                  if (motion.overlap(i) > 0)
                    (
                      x: geometry.centreX(i.toDouble(), direction),
                      weight: motion.overlap(i),
                    ),
              ],
              color: color,
            ),
          ),
        ),
      ),
    );
  }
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
    required this.halo,
    required this.onTap,
  });

  final EisnNavigationItem item;

  /// Size of the resting highlight, which the focus ring surrounds.
  final Size ringSize;

  /// Corner radius of the resting highlight.
  final double ringRadius;

  /// Position for screen readers, such as "Tab 2 of 5".
  final String hint;
  final bool selected;
  final double scale;
  final Color color;

  /// Colour of the outline around the icon's strokes, or null for none.
  final Color? halo;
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
    final halo = widget.halo;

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
                      // One [Space.xxs] outside the highlight.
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
                      halo: halo,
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
