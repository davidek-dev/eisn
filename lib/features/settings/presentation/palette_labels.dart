import '../../../core/design/palette.dart';
import '../../../l10n/app_localizations.dart';

/// Lowercase display name of [palette] from the localizations. An id this
/// build does not know is shown as it is.
String paletteName(AppLocalizations l10n, AccentPalette palette) =>
    switch (palette.id) {
      'coral' => l10n.settingsThemeNameCoral,
      'spinel' => l10n.settingsThemeNameSpinel,
      'laelia' => l10n.settingsThemeNameLaelia,
      'benzol' => l10n.settingsThemeNameBenzol,
      'sea' => l10n.settingsThemeNameSea,
      'olympic' => l10n.settingsThemeNameOlympic,
      'apricot' => l10n.settingsThemeNameApricot,
      final other => other,
    };
