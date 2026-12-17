import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../plan/presentation/today_screen.dart';
import 'placeholder_screen.dart';

/// Root layout with the five sections. Replaced by go_router in EIS-7.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final Widget body = switch (_index) {
      0 => const TodayScreen(),
      1 => PlaceholderScreen(title: l10n.sectionRun, version: 'v0.3'),
      2 => PlaceholderScreen(title: l10n.sectionStrength, version: 'v0.2'),
      3 => PlaceholderScreen(title: l10n.sectionSleep, version: 'v0.2'),
      _ => PlaceholderScreen(title: l10n.sectionBody, version: 'v0.4'),
    };

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.calendar_today_outlined),
            label: l10n.sectionPlan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.directions_run),
            label: l10n.sectionRun,
          ),
          NavigationDestination(
            icon: const Icon(Icons.fitness_center),
            label: l10n.sectionStrength,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bedtime_outlined),
            label: l10n.sectionSleep,
          ),
          NavigationDestination(
            icon: const Icon(Icons.accessibility_new),
            label: l10n.sectionBody,
          ),
        ],
      ),
    );
  }
}
