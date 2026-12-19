import 'package:material_ui/material_ui.dart';

import 'core/design/theme.dart';
import 'features/shell/startup_gate.dart';
import 'l10n/app_localizations.dart';

class EisnApp extends StatelessWidget {
  const EisnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: EisnTheme.light(),
      darkTheme: EisnTheme.dark(),
      home: const StartupGate(),
    );
  }
}
