import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/design/palette.dart';
import 'core/design/theme.dart';
import 'features/settings/presentation/theme_view_model.dart';
import 'features/shell/app_router.dart';
import 'features/shell/startup_gate.dart';
import 'l10n/app_localizations.dart';

class EisnApp extends ConsumerWidget {
  const EisnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Loaded before the first frame (see `main`); a reload or an error
    // keeps the last palette, so the colours never jump back to coral.
    final palette =
        ref.watch(themeViewModelProvider).value ?? Palettes.defaultPalette;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // The design is dark only (owner, 2026-12-29): black means looking, a
      // full colour means recording.
      theme: EisnTheme.dark(palette),
      routerConfig: ref.watch(appRouterProvider),
      // The router stays mounted under the startup animation, which hands
      // over to it once the preload is done.
      builder: (context, child) => StartupGate(home: child!),
    );
  }
}
