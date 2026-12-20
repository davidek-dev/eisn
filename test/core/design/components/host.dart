import 'package:eisn/core/design/theme.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Hosts [child] in the eisn. theme with localizations, centred.
Widget host(
  Widget child, {
  double textScale = 1,
  Brightness brightness = Brightness.dark,
  bool scroll = false,
}) => MaterialApp(
  theme: brightness == Brightness.dark ? EisnTheme.dark() : EisnTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: scroll
            ? SingleChildScrollView(child: child)
            : Center(child: child),
      ),
    ),
  ),
);
