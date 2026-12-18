import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/backdrop_sample.dart';
import '../../core/design/highlight_style_picker.dart';
import '../../core/design/icons.dart';
import '../../core/design/nav_highlight_style.dart';
import '../../core/design/navigation_bar.dart';
import '../../core/design/number_preview.dart';
import '../../l10n/app_localizations.dart';
import '../plan/presentation/today_screen.dart';
import 'placeholder_screen.dart';

/// Root layout with the five sections. Replaced by go_router in EIS-7.
///
/// The body extends behind the floating navigation bar, so content scrolls
/// under the glass. Scrolling content pads its end by the bar's height,
/// which the Scaffold reports as the bottom padding.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.showNumberPreview = kDebugMode});

  /// Shows the [HighlightStylePicker], the number style [NumberPreview] and
  /// a [BackdropSample] under the plan tab. Debug builds only; EIS-6
  /// replaces them with the component gallery.
  final bool showNumberPreview;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  NavHighlightStyle _highlightStyle = NavHighlightStyle.glass;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final Widget body = switch (_index) {
      0 when widget.showNumberPreview => Builder(
        builder: (context) => SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TodayScreen(),
              HighlightStylePicker(
                value: _highlightStyle,
                onChanged: (style) => setState(() => _highlightStyle = style),
              ),
              const NumberPreview(),
              const BackdropSample(),
            ],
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
        style: _highlightStyle,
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
