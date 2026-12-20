import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../nav_glass.dart';
import '../tokens.dart';

/// A top app bar in the same frosted glass as the navigation bar: the
/// content behind is blurred, a translucent fill lies on top and a
/// hairline marks the lower edge. Nothing tints when content scrolls
/// under it.
///
/// Use it as `Scaffold.appBar` with `extendBodyBehindAppBar: true` and pad
/// the scrolling content by the status bar inset plus
/// [preferredSize]`.height`, so the blur has something to show.
///
/// The platform back button appears when the route can pop. The title is
/// a screen reader header.
class EisnGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EisnGlassAppBar({required this.title, this.actions, super.key});

  final String title;

  /// Trailing controls, each at least [Sizes.tapTarget] wide.
  final List<Widget>? actions;

  /// Toolbar height without the status bar inset, which the widget adds
  /// itself.
  @override
  Size get preferredSize => const Size.fromHeight(Sizes.tapTarget + Space.s);

  static final ImageFilter _blur = ImageFilter.blur(
    sigmaX: Glass.blur,
    sigmaY: Glass.blur,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = GlassColors.of(theme.brightness);
    final canPop = Navigator.canPop(context);

    return ClipRect(
      child: BackdropFilter(
        filter: _blur,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.fill,
            border: Border(
              bottom: BorderSide(color: colors.edgeLow, width: Sizes.hairline),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: preferredSize.height,
              child: Row(
                children: [
                  if (canPop)
                    const BackButton()
                  else
                    const SizedBox(width: Space.l),
                  Expanded(
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: Sizes.toolbarTitleMaxScale,
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ),
                  ),
                  ...?actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
