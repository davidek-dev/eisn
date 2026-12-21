import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../nav_glass.dart';
import '../tokens.dart';

/// How a card is drawn.
enum EisnCardVariant {
  /// Surface colour with a hairline outline.
  outlined,

  /// Surface colour, no outline.
  filled,

  /// Frosted glass like the navigation bar: blurs what is behind it. Place
  /// it over content or an image, or the blur has nothing to show.
  glass,
}

/// A surface for content.
///
/// Without [onTap] it is static. With [onTap] the whole card is one
/// button of at least [Sizes.tapTarget] that merges its texts into one
/// label. [selected] outlines the card in the accent, for choosing one of
/// several cards.
class EisnCard extends StatelessWidget {
  const EisnCard({
    required this.child,
    this.onTap,
    this.variant = EisnCardVariant.outlined,
    this.selected = false,
    this.padding = const EdgeInsets.all(Space.l),
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EisnCardVariant variant;
  final bool selected;
  final EdgeInsetsGeometry padding;

  static final ImageFilter _blur = ImageFilter.blur(
    sigmaX: Glass.blur,
    sigmaY: Glass.blur,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final glass = GlassColors.of(theme.brightness);
    final radius = BorderRadius.circular(Radii.l);

    final BorderSide side = selected
        ? BorderSide(color: scheme.primary, width: Sizes.controlStroke)
        : switch (variant) {
            EisnCardVariant.outlined => BorderSide(
              color: scheme.outlineVariant,
              width: Sizes.hairline,
            ),
            EisnCardVariant.filled => BorderSide.none,
            EisnCardVariant.glass => BorderSide(
              color: glass.edgeLow,
              width: Sizes.hairline,
            ),
          };
    final shape = RoundedRectangleBorder(borderRadius: radius, side: side);
    final isGlass = variant == EisnCardVariant.glass;

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = MergeSemantics(
        child: Semantics(
          button: true,
          container: true,
          selected: selected,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
              child: content,
            ),
          ),
        ),
      );
    }

    if (selected && onTap == null) {
      content = Semantics(selected: true, container: true, child: content);
    }

    final card = Material(
      color: isGlass ? glass.fill : scheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    if (!isGlass) return card;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(filter: _blur, child: card),
    );
  }
}
