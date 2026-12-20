import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/navigation_bar.dart';
import '../../l10n/app_localizations.dart';
import 'section.dart';

/// Root layout around the five section branches of the router.
///
/// The body extends behind the floating navigation bar, so content scrolls
/// under the glass. Scrolling content pads its end by the bar's height,
/// which the Scaffold reports as the bottom padding.
///
/// Back on a section other than plan returns to plan first; back on plan
/// leaves the app.
class ShellScaffold extends StatelessWidget {
  const ShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int index) {
    // Tapping the current tab again returns to the root of that section.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final index = navigationShell.currentIndex;

    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        extendBody: true,
        body: SafeArea(bottom: false, child: navigationShell),
        bottomNavigationBar: EisnNavigationBar(
          selectedIndex: index,
          onSelected: _select,
          items: [
            for (final section in Section.values)
              EisnNavigationItem(
                icon: section.icon,
                label: section.label(l10n),
              ),
          ],
        ),
      ),
    );
  }
}
