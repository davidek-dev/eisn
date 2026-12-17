import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/wordmark.dart';
import '../../../l10n/app_localizations.dart';

/// First screen of the app. Filled with real sessions in EIS-11.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final isRestDay = now.weekday == DateTime.friday;

    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Wordmark(),
          const SizedBox(height: Space.xxl),
          Text(l10n.todayTitle, style: text.headlineMedium),
          const SizedBox(height: Space.xs),
          Text(
            DateFormat.MMMMEEEEd().format(now).toLowerCase(),
            style: text.bodyMedium,
          ),
          if (isRestDay) ...[
            const SizedBox(height: Space.xl),
            Text(l10n.restDay, style: text.titleLarge),
          ],
        ],
      ),
    );
  }
}
