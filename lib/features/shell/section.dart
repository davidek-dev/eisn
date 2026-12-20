import '../../core/design/icons.dart';
import '../../l10n/app_localizations.dart';

/// The five top-level sections, in navigation order.
///
/// The enum order is the branch order of the shell route, so
/// `Section.values[i]` is the section of tab `i`.
enum Section {
  plan('/plan', EisnIcons.plan, null),
  run('/run', EisnIcons.run, 'v0.3'),
  strength('/strength', EisnIcons.strength, 'v0.2'),
  sleep('/sleep', EisnIcons.sleep, 'v0.2'),
  body('/body', EisnIcons.body, 'v0.4');

  const Section(this.path, this.icon, this.availableIn);

  /// Root location of the section.
  final String path;

  /// Thin line icon that matches the wordmark, see [EisnIcons].
  final EisnIconData icon;

  /// Release that ships the section; null while it is already built. Shown
  /// by the empty state of sections that come later.
  final String? availableIn;

  /// Lowercase label from the localizations.
  String label(AppLocalizations l10n) => switch (this) {
    plan => l10n.sectionPlan,
    run => l10n.sectionRun,
    strength => l10n.sectionStrength,
    sleep => l10n.sectionSleep,
    body => l10n.sectionBody,
  };
}
