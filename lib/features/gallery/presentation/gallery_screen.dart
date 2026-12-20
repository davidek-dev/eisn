import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'gallery_numbers.dart';
import 'gallery_section.dart';
import 'sections/feedback_section.dart';
import 'sections/form_section.dart';
import 'sections/layout_section.dart';
import 'sections/variants_section.dart';

/// Whether the component gallery may be shown. Debug builds only.
bool get galleryAvailable => kDebugMode;

/// Location of the gallery in the app router. Registered only when the
/// gallery is available (debug builds).
const galleryPath = '/gallery';

/// Every component in every state, plus the number styles, for judging
/// them on a device. A plain widget with its own [Scaffold], so it works
/// as a pushed route or inside any router.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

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
            GallerySection(
              title: l10n.gallerySectionAppBar,
              // The bar above is the live sample; this note names it.
              children: [Text(l10n.galleryAppBarNote)],
            ),
            const VariantsSection(),
            const FormSection(),
            const FeedbackSection(),
            const LayoutSection(),
            GallerySection(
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
            GallerySection(
              title: l10n.gallerySectionNumbers,
              children: const [GalleryNumbers()],
            ),
          ],
        ),
      ),
    );
  }
}
