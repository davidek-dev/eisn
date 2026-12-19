import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/design/theme.dart';
import 'features/shell/app_router.dart';
import 'features/shell/startup_gate.dart';
import 'l10n/app_localizations.dart';

class EisnApp extends ConsumerWidget {
  const EisnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: EisnTheme.light(),
      darkTheme: EisnTheme.dark(),
      routerConfig: ref.watch(appRouterProvider),
      // The router stays mounted under the startup animation, which hands
      // over to it once the preload is done.
      builder: (context, child) => StartupGate(home: child!),
    );
  }
}
