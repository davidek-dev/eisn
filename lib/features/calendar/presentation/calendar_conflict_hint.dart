import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/plan_date.dart';
import 'calendar_conflicts_provider.dart';

/// A small note under a day of the week view when a planned session
/// overlaps another event in the user's calendar. Shows nothing otherwise,
/// while loading and on errors. Never changes the calendar.
class CalendarConflictHint extends ConsumerWidget {
  const CalendarConflictHint({
    required this.monday,
    required this.day,
    super.key,
  });

  /// Monday of the shown week.
  final PlanDate monday;

  /// The day of the row the hint belongs to.
  final PlanDate day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conflicts = ref.watch(weekConflictsProvider(monday)).value?[day];
    if (conflicts == null || conflicts.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final time = DateFormat.Hm();
    final text = [
      for (final c in conflicts)
        l10n.calendarConflictHint(
          c.busy.title,
          time.format(c.busy.start),
          time.format(c.busy.end),
        ),
    ].join('\n');
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(text, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}
