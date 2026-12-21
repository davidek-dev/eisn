import 'package:material_ui/material_ui.dart';

import '../../../../core/design/components/components.dart';
import '../../../../core/design/glyphs.dart';
import '../../../../core/design/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../gallery_section.dart';

/// Buttons, chips, cards, metric tiles and session rows in every variant.
class VariantsSection extends StatefulWidget {
  const VariantsSection({super.key});

  @override
  State<VariantsSection> createState() => _VariantsSectionState();
}

class _VariantsSectionState extends State<VariantsSection> {
  String _choice = 'easy';
  bool _filter = true;
  bool _selectedCard = true;
  bool _row = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final variants = {
      EisnButtonVariant.filled: l10n.galleryWordFilled,
      EisnButtonVariant.tonal: l10n.galleryWordTonal,
      EisnButtonVariant.outlined: l10n.galleryWordOutlined,
      EisnButtonVariant.text: l10n.galleryWordText,
      EisnButtonVariant.destructive: l10n.galleryWordDestructive,
    };
    final sizes = {
      EisnButtonSize.small: l10n.galleryWordSmall,
      EisnButtonSize.regular: l10n.galleryWordRegular,
      EisnButtonSize.large: l10n.galleryWordLarge,
    };

    return Column(
      children: [
        GallerySection(
          title: l10n.gallerySectionButtons,
          children: [
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final MapEntry(:key, :value) in variants.entries)
                  EisnButton(label: value, variant: key, onPressed: () {}),
              ],
            ),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final MapEntry(:key, :value) in sizes.entries)
                  EisnButton(label: value, size: key, onPressed: () {}),
              ],
            ),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                EisnButton(
                  label: l10n.galleryWordIcon,
                  icon: EisnGlyphs.plus,
                  onPressed: () {},
                ),
                EisnButton(
                  label: l10n.commonLoading,
                  loading: true,
                  onPressed: () {},
                ),
                EisnButton(label: l10n.galleryDisabled, onPressed: null),
                EisnButton(
                  label: l10n.galleryDisabled,
                  variant: EisnButtonVariant.outlined,
                  onPressed: null,
                ),
              ],
            ),
          ],
        ),
        GallerySection(
          title: l10n.gallerySectionChips,
          children: [
            Wrap(
              spacing: Space.s,
              children: [
                for (final (id, label) in [
                  ('easy', l10n.galleryChipEasy),
                  ('tempo', l10n.galleryChipTempo),
                  ('long', l10n.galleryChipLong),
                ])
                  EisnChip(
                    label: label,
                    selected: _choice == id,
                    onSelected: (_) => setState(() => _choice = id),
                  ),
                EisnChip(label: l10n.galleryDisabled),
              ],
            ),
            Wrap(
              spacing: Space.s,
              children: [
                EisnChip.filter(
                  label: l10n.galleryWordFilter,
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                EisnChip.input(label: l10n.galleryWordInput, onDeleted: () {}),
                EisnChip.assist(
                  label: l10n.galleryWordAssist,
                  icon: EisnGlyphs.plus,
                  onPressed: () {},
                ),
              ],
            ),
          ],
        ),
        GallerySection(
          title: l10n.gallerySectionCards,
          children: [
            EisnCard(child: Text(l10n.galleryCardBody)),
            EisnCard(
              variant: EisnCardVariant.filled,
              child: Text(l10n.galleryWordFilled),
            ),
            EisnCard(
              variant: EisnCardVariant.glass,
              child: Text(l10n.galleryWordGlass),
            ),
            EisnCard(
              selected: _selectedCard,
              onTap: () => setState(() => _selectedCard = !_selectedCard),
              child: Text(l10n.galleryWordSelected),
            ),
          ],
        ),
        GallerySection(
          title: l10n.gallerySectionTiles,
          children: [
            Row(
              children: [
                Expanded(
                  child: EisnMetricTile(
                    value: '4:15',
                    unit: l10n.galleryUnitPace,
                    label: l10n.galleryMetricPace,
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: EisnMetricTile(
                    value: '12.4',
                    unit: l10n.galleryUnitDistance,
                    label: l10n.galleryMetricDistance,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: EisnMetricTile(
                    size: EisnMetricSize.compact,
                    value: '152',
                    unit: l10n.galleryUnitBpm,
                    label: l10n.galleryWordCompact,
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: EisnMetricTile(
                    size: EisnMetricSize.compact,
                    value: '4:10',
                    unit: l10n.galleryUnitPace,
                    label: l10n.galleryMetricPace,
                    trend: EisnTrend.down,
                    delta: '0:05',
                  ),
                ),
              ],
            ),
            EisnMetricTile(
              size: EisnMetricSize.large,
              value: '42',
              unit: l10n.galleryUnitDistance,
              label: l10n.galleryWordLarge,
              trend: EisnTrend.up,
              delta: '4',
            ),
            EisnMetricTile(
              value: '8/12',
              label: l10n.galleryWordDotted,
              trend: EisnTrend.flat,
              progress: 8 / 12,
            ),
          ],
        ),
        GallerySection(
          title: l10n.gallerySectionRows,
          children: [
            EisnSessionRow(
              title: l10n.galleryRowTitle,
              subtitle: l10n.galleryRowSubtitle,
              checked: _row,
              onChanged: (v) => setState(() => _row = v),
              trailing: const EisnBadge(label: '3'),
            ),
            EisnSessionRow(
              title: l10n.galleryRowTitleDone,
              state: EisnSessionState.done,
              onChanged: (_) {},
            ),
            EisnSessionRow(
              title: l10n.galleryWordSkipped,
              state: EisnSessionState.skipped,
              onChanged: (_) {},
            ),
            EisnSessionRow(
              title: l10n.galleryWordRest,
              state: EisnSessionState.rest,
              onChanged: (_) {},
            ),
            EisnSessionRow(title: l10n.galleryDisabled, onChanged: null),
          ],
        ),
      ],
    );
  }
}
