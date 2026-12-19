import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'gallery_numbers.dart';

/// Whether the component gallery may be shown. Debug builds only.
bool get galleryAvailable => kDebugMode;

/// Location of the gallery in the app router. Registered only when the
/// gallery is available (debug builds).
const galleryPath = '/gallery';

/// Every component in every state, plus the number styles, for judging
/// them on a device. A plain widget with its own [Scaffold], so it works
/// as a pushed route or inside any router.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  String _chip = 'easy';
  bool _rowChecked = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: EisnGlassAppBar(title: l10n.galleryTitle),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(Space.l).copyWith(
            top:
                MediaQuery.paddingOf(context).top +
                const EisnGlassAppBar(title: '').preferredSize.height +
                Space.l,
          ),
          children: [
            _Section(
              title: l10n.gallerySectionAppBar,
              children: [
                // The bar above is the live sample; this note names it.
                Text(l10n.galleryAppBarNote),
              ],
            ),
            _Section(
              title: l10n.gallerySectionCards,
              children: [
                EisnCard(child: Text(l10n.galleryCardBody)),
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
              ],
            ),
            _Section(
              title: l10n.gallerySectionButtons,
              children: [
                EisnPrimaryButton(label: l10n.galleryPrimary, onPressed: () {}),
                EisnPrimaryButton(label: l10n.galleryDisabled, onPressed: null),
                EisnSecondaryButton(
                  label: l10n.gallerySecondary,
                  onPressed: () {},
                ),
                EisnSecondaryButton(
                  label: l10n.galleryDisabled,
                  onPressed: null,
                ),
              ],
            ),
            _Section(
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
                        selected: _chip == id,
                        onSelected: (_) => setState(() => _chip = id),
                      ),
                    EisnChip(label: l10n.galleryDisabled),
                  ],
                ),
              ],
            ),
            _Section(
              title: l10n.gallerySectionRows,
              children: [
                EisnSessionRow(
                  title: l10n.galleryRowTitle,
                  subtitle: l10n.galleryRowSubtitle,
                  checked: _rowChecked,
                  onChanged: (v) => setState(() => _rowChecked = v),
                ),
                EisnSessionRow(
                  title: l10n.galleryRowTitleDone,
                  checked: true,
                  onChanged: (_) {},
                ),
                EisnSessionRow(
                  title: l10n.galleryDisabled,
                  checked: false,
                  onChanged: null,
                ),
              ],
            ),
            _Section(
              title: l10n.gallerySectionSheet,
              children: [
                EisnSecondaryButton(
                  label: l10n.galleryOpenSheet,
                  onPressed: () => showEisnBottomSheet<void>(
                    context: context,
                    builder: (sheet) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.gallerySheetTitle,
                          style: Theme.of(sheet).textTheme.titleLarge,
                        ),
                        const SizedBox(height: Space.l),
                        EisnPrimaryButton(
                          label: l10n.galleryClose,
                          onPressed: () => Navigator.of(sheet).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            _Section(
              title: l10n.gallerySectionNumbers,
              children: const [GalleryNumbers()],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          for (final child in children) ...[
            const SizedBox(height: Space.m),
            child,
          ],
        ],
      ),
    );
  }
}
