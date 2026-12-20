import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';

/// Live preview of the colour theme: a few real components in the colours
/// of the theme in force, and the three role colours with a caption each.
///
/// Reads the colours from the surrounding [Theme], so it changes the moment
/// a theme is chosen. The role dots are graphics only: the caption stands
/// beside them, never on them. This file is reviewed in
/// `test/core/design/role_colors_usage_test.dart`.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return EisnCard(
      variant: EisnCardVariant.filled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.settingsPreviewTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: Space.m),
          EisnPrimaryButton(
            label: l10n.settingsPreviewAction,
            onPressed: () {},
          ),
          const SizedBox(height: Space.m),
          EisnLinearProgress(
            value: 0.6,
            semanticLabel: l10n.settingsPreviewProgress,
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              _Role(color: scheme.primary, caption: l10n.settingsPreviewAccent),
              _Role(
                color: scheme.secondary,
                caption: l10n.settingsPreviewSecondary,
              ),
              _Role(
                color: scheme.tertiary,
                caption: l10n.settingsPreviewTertiary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Role extends StatelessWidget {
  const _Role({required this.color, required this.caption});

  final Color color;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          ExcludeSemantics(
            child: SizedBox.square(
              dimension: Sizes.glyph,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          Flexible(
            child: Text(caption, style: Theme.of(context).textTheme.labelSmall),
          ),
        ],
      ),
    );
  }
}
