import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../l10n/app_localizations.dart';

/// Empty state for sections that ship in a later version.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.version,
  });

  final String title;
  final String version;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Space.xl),
          Semantics(
            header: true,
            child: Text(title, style: text.headlineMedium),
          ),
          const SizedBox(height: Space.s),
          Text(
            AppLocalizations.of(context).comingSoon(version),
            style: text.bodyMedium,
          ),
        ],
      ),
    );
  }
}
