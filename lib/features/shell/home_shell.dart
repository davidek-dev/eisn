import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/highlight_style_picker.dart';
import '../../core/design/navigation_bar.dart';
import '../../core/design/number_preview.dart';
import '../../l10n/app_localizations.dart';
import '../plan/presentation/today_screen.dart';
import 'placeholder_screen.dart';

/// Root layout with the five sections. Replaced by go_router in EIS-7.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.showNumberPreview = kDebugMode});

  /// Shows the [HighlightStylePicker] and the number style [NumberPreview]
  /// under the plan tab. Debug builds only; EIS-6 replaces them with the
  /// component gallery.
  final bool showNumberPreview;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  NavHighlightStyle _highlightStyle = NavHighlightStyle.square;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final Widget body = switch (_index) {
      0 when widget.showNumberPreview => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TodayScreen(),
            HighlightStylePicker(
              value: _highlightStyle,
              onChanged: (style) => setState(() => _highlightStyle = style),
            ),
            const NumberPreview(),
          ],
        ),
      ),
      0 => const TodayScreen(),
      1 => PlaceholderScreen(title: l10n.sectionRun, version: 'v0.3'),
      2 => PlaceholderScreen(title: l10n.sectionStrength, version: 'v0.2'),
      3 => PlaceholderScreen(title: l10n.sectionSleep, version: 'v0.2'),
      _ => PlaceholderScreen(title: l10n.sectionBody, version: 'v0.4'),
    };

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: EisnNavigationBar(
        selectedIndex: _index,
        highlightStyle: _highlightStyle,
        onSelected: (i) => setState(() => _index = i),
        items: [
          EisnNavigationItem(
            icon: Icons.calendar_today_outlined,
            label: l10n.sectionPlan,
          ),
          EisnNavigationItem(
            icon: Icons.directions_run_outlined,
            label: l10n.sectionRun,
          ),
          EisnNavigationItem(
            icon: Icons.fitness_center_outlined,
            label: l10n.sectionStrength,
          ),
          EisnNavigationItem(
            icon: Icons.bedtime_outlined,
            label: l10n.sectionSleep,
          ),
          EisnNavigationItem(
            icon: Icons.accessibility_new_outlined,
            label: l10n.sectionBody,
          ),
        ],
      ),
    );
  }
}
