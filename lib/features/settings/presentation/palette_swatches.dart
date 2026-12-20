import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/tokens.dart';

/// Three round dots in the accent, secondary and tertiary colour of
/// [palette] in the brightness of the current theme.
///
/// Graphics only: the dots carry no text and are hidden from screen
/// readers, the option next to them is labelled by name. This file is
/// reviewed in `test/core/design/role_colors_usage_test.dart`.
class PaletteSwatches extends StatelessWidget {
  const PaletteSwatches({required this.palette, super.key});

  final AccentPalette palette;

  @override
  Widget build(BuildContext context) {
    final roles = palette.of(Theme.of(context).brightness);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in [roles.accent, roles.secondary, roles.tertiary])
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Space.xs),
              child: SizedBox.square(
                dimension: Sizes.glyph,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
