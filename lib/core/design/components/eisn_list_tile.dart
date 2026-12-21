import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../glyphs.dart';
import '../icons.dart';
import '../tokens.dart';

/// A row for lists and settings: optional [leading] widget, a title with
/// an optional subtitle, a [trailing] widget and an optional chevron for
/// rows that open another screen. With [onTap] the row is one button of at
/// least 48 dp that reads as "title, subtitle".
class EisnListTile extends StatelessWidget {
  const EisnListTile({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = this.subtitle;

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s,
          vertical: Space.s,
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: Space.m)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyLarge),
                  if (subtitle != null)
                    Text(subtitle, style: theme.textTheme.labelSmall),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.s),
              trailing!,
            ],
            if (showChevron) ...[
              const SizedBox(width: Space.s),
              EisnIcon(
                EisnGlyphs.chevronRight,
                color: scheme.onSurfaceVariant,
                size: Sizes.icon,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: true,
        container: true,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap!();
          },
          borderRadius: BorderRadius.circular(Radii.m),
          child: row,
        ),
      ),
    );
  }
}
