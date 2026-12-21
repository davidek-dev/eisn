import 'package:material_ui/material_ui.dart';

import '../../../../core/design/components/components.dart';
import '../../../../core/design/glyphs.dart';
import '../../../../core/design/icons.dart';
import '../../../../core/design/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../gallery_section.dart';

/// Tabs, list tiles, section header, divider, badge, avatar and the pain
/// traffic light.
class LayoutSection extends StatefulWidget {
  const LayoutSection({super.key});

  @override
  State<LayoutSection> createState() => _LayoutSectionState();
}

class _LayoutSectionState extends State<LayoutSection> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return GallerySection(
      title: l10n.gallerySectionLayout,
      children: [
        EisnTabs(
          labels: [
            l10n.galleryTabOne,
            l10n.galleryTabTwo,
            l10n.galleryTabThree,
          ],
          selectedIndex: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        EisnSectionHeader(
          title: l10n.galleryHeaderTitle,
          actionLabel: l10n.galleryHeaderAction,
          onAction: () {},
        ),
        EisnCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              EisnListTile(
                title: l10n.galleryListTitle,
                subtitle: l10n.galleryListSubtitle,
                leading: EisnIcon(
                  EisnIcons.run,
                  color: scheme.onSurface,
                  size: Sizes.icon,
                ),
                showChevron: true,
                onTap: () {},
              ),
              const EisnDivider(indent: Space.xl + Space.s),
              EisnListTile(
                title: l10n.galleryWordSwitch,
                trailing: const EisnBadge(label: '2', accent: true),
                onTap: () {},
              ),
              const EisnDivider(),
              EisnListTile(
                title: l10n.galleryWordAvatar,
                leading: EisnAvatar(name: l10n.galleryPersonName),
                trailing: EisnIcon(
                  EisnGlyphs.check,
                  color: scheme.onSurfaceVariant,
                  size: Sizes.icon,
                ),
              ),
            ],
          ),
        ),
        GalleryCaption(
          l10n.galleryWordBadge,
          child: Wrap(
            spacing: Space.s,
            children: [
              EisnBadge(label: l10n.galleryWordBadge),
              EisnBadge(label: l10n.galleryWordSelected, accent: true),
            ],
          ),
        ),
        GalleryCaption(
          l10n.galleryWordPain,
          child: Wrap(
            spacing: Space.l,
            runSpacing: Space.s,
            children: [
              for (final level in EisnSignalLevel.values)
                EisnPainIndicator(level: level),
            ],
          ),
        ),
      ],
    );
  }
}
