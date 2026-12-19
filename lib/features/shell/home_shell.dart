import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/components/components.dart';
import '../../core/design/icons.dart';
import '../../core/design/navigation_bar.dart';
import '../../core/design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../gallery/presentation/gallery_screen.dart';
import '../plan/presentation/today_screen.dart';
import 'placeholder_screen.dart';

/// Root layout with the five sections. Replaced by go_router in EIS-7.
///
/// The body extends behind the floating navigation bar, so content scrolls
/// under the glass. Scrolling content pads its end by the bar's height,
/// which the Scaffold reports as the bottom padding.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.showGallery = kDebugMode});

  /// Shows a button under the plan tab that opens the [GalleryScreen].
  /// Debug builds only.
  final bool showGallery;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final Widget body = switch (_index) {
      0 when widget.showGallery => Builder(
        builder: (context) => SizedBox.expand(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TodayScreen(),
                Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: EisnSecondaryButton(
                    label: l10n.galleryOpen,
                    onPressed: () => openGallery(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      0 => const TodayScreen(),
      1 => PlaceholderScreen(title: l10n.sectionRun, version: 'v0.3'),
      2 => PlaceholderScreen(title: l10n.sectionStrength, version: 'v0.2'),
      3 => PlaceholderScreen(title: l10n.sectionSleep, version: 'v0.2'),
      _ => PlaceholderScreen(title: l10n.sectionBody, version: 'v0.4'),
    };

    return Scaffold(
      extendBody: true,
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: EisnNavigationBar(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
        // Thin line icons that match the wordmark, see [EisnIcons].
        items: [
          EisnNavigationItem(icon: EisnIcons.plan, label: l10n.sectionPlan),
          EisnNavigationItem(icon: EisnIcons.run, label: l10n.sectionRun),
          EisnNavigationItem(
            icon: EisnIcons.strength,
            label: l10n.sectionStrength,
          ),
          EisnNavigationItem(icon: EisnIcons.sleep, label: l10n.sectionSleep),
          EisnNavigationItem(icon: EisnIcons.body, label: l10n.sectionBody),
        ],
      ),
    );
  }
}
