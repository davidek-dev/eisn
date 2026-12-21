import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../tokens.dart';

/// The pain traffic light: a dot in one of the three [EisnSignal] colours
/// and always a text label next to it, so the level never depends on
/// colour alone. [label] overrides the default words.
///
/// The signal colours are the only colours outside the accent, secondary
/// and tertiary roles; they live in [EisnSignal] and are not for anything
/// but this indicator.
class EisnPainIndicator extends StatelessWidget {
  const EisnPainIndicator({required this.level, this.label, super.key});

  final EisnSignalLevel level;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final word = switch (level) {
      EisnSignalLevel.green => l10n.commonPainGreen,
      EisnSignalLevel.amber => l10n.commonPainAmber,
      EisnSignalLevel.red => l10n.commonPainRed,
    };
    // The level word is always visible, so it never depends on colour.
    final text = label == null ? word : l10n.commonPainWithLabel(word, label!);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EisnPainDot(level: level),
          const SizedBox(width: Space.s),
          Flexible(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

/// Just the dot of the pain traffic light, for rows that already carry the
/// level in words, such as the options of a choice. Decorative: it is not
/// read out.
class EisnPainDot extends StatelessWidget {
  const EisnPainDot({required this.level, super.key});

  final EisnSignalLevel level;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: EisnSignal.of(Theme.of(context).brightness, level),
        ),
        child: const SizedBox.square(dimension: Sizes.loaderDot),
      ),
    );
  }
}
