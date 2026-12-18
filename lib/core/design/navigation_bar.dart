import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dot_block.dart';
import 'motion.dart';
import 'tokens.dart';

/// One destination of [EisnNavigationBar].
@immutable
class EisnNavigationItem {
  const EisnNavigationItem({required this.icon, required this.label});

  /// Outlined icon. Muted when inactive; drawn inside the highlight when
  /// active.
  final IconData icon;

  /// Read by screen readers and shown as a tooltip; never drawn in the bar.
  final String label;
}

/// Icon-only bottom navigation with a sliding dot-matrix highlight.
///
/// A block of round accent dots, echoing the Doto number face, sits behind
/// the active icon (see [DotBlockGeometry]). On a new selection it slides
/// to the next item on a spring, stretching toward where it is going and
/// settling back with a slight overshoot, while the new icon pops and
/// returns to rest. The dots stay on a fixed grid, so they light up ahead
/// of the block and go out behind it. As the block covers an icon, the
/// icon takes the background colour with a thin accent outline, so it
/// stays legible over the gaps between dots. No ink ripple. Taps give a
/// light impact. With reduced motion the block jumps without stretch,
/// spring or pop.
///
/// Screen readers hear the label, the selected state and the tab position.
/// With a keyboard or D-pad, Tab moves focus, Enter or Space selects, and
/// the focused item shows an outline ring in the foreground colour around
/// the block.
class EisnNavigationBar extends StatefulWidget {
  const EisnNavigationBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Finds the dot block in tests.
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
    with SingleTickerProviderStateMixin {
  /// Highlight position in item units: 0 is the centre of the first item.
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
    final direction = Directionality.of(context);
    final accent = theme.colorScheme.primary;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: Sizes.navigationBar,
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
                  final motion = reduceMotion
                      ? _HighlightMotion(
                          position: widget.selectedIndex.toDouble(),
                          velocity: 0,
                          restWidth: geometry.restSize.width,
                          itemWidth: geometry.itemWidth,
                        )
                      : _HighlightMotion(
                          position: _position.value,
                          velocity: _position.velocity,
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
                      Row(
                        children: [
                          for (final (i, item) in widget.items.indexed)
                            Expanded(
                              child: _NavigationButton(
                                item: item,
                                ringSize: geometry.restSize,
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
                                  theme.scaffoldBackgroundColor,
                                  motion.overlap(i),
                                )!,
                                halo: motion.overlap(i) > 0
                                    ? accent.withValues(
                                        alpha: accent.a * motion.overlap(i),
                                      )
                                    : null,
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

/// Offsets of the outline copies, evenly around the glyph.
final List<Offset> _haloOffsets = [
  for (var i = 0; i < Sizes.navigationIconHaloSteps; i++)
    Offset.fromDirection(
      i * 2 * math.pi / Sizes.navigationIconHaloSteps,
      Sizes.navigationIconHalo,
    ),
];

class _NavigationButton extends StatefulWidget {
  const _NavigationButton({
    required this.item,
    required this.ringSize,
    required this.hint,
    required this.selected,
    required this.scale,
    required this.color,
    required this.halo,
    required this.onTap,
  });

  final EisnNavigationItem item;

  /// Size of the resting block, which the focus ring surrounds.
  final Size ringSize;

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
                      // One [Space.xxs] outside the block.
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
                          borderRadius: BorderRadius.circular(Radii.s),
                        ),
                      ),
                    ),
                  Transform.scale(
                    scale: widget.scale,
                    child: Icon(
                      widget.item.icon,
                      size: Sizes.navigationIcon,
                      color: widget.color,
                      shadows: halo == null
                          ? null
                          : [
                              for (final offset in _haloOffsets)
                                Shadow(color: halo, offset: offset),
                            ],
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
