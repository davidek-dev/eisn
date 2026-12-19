import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/design/palette_choice.dart';
import 'core/design/theme.dart';
import 'features/shell/home_shell.dart';
import 'l10n/app_localizations.dart';

class EisnApp extends ConsumerWidget {
  const EisnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The current palette unless the debug palette picker chose another.
    final palette = ref.watch(paletteChoiceProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: EisnTheme.light(palette: palette),
      darkTheme: EisnTheme.dark(palette: palette),
      home: const HomeShell(),
    );
  }
}
