import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'plan_setup_view_model.dart';

/// Location of the plan setup screen in the app router.
const planSetupPath = '/plan-setup';

/// Plan setup: the weekdays with a run. Starting the plan makes the choice
/// the plan and begins the run/walk progression again today (EIS-51).
class PlanSetupScreen extends ConsumerWidget {
  const PlanSetupScreen({required this.onDone, super.key});

  /// Called after the plan was stored, to leave the screen.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(planSetupViewModelProvider);
    final viewModel = ref.read(planSetupViewModelProvider.notifier);

    Future<void> start() async {
      final confirmed = await showEisnDialog(
        context: context,
        title: l10n.planSetupConfirmTitle,
        body: l10n.planSetupConfirmBody,
        confirmLabel: l10n.planSetupConfirmAction,
        cancelLabel: l10n.planSetupCancel,
      );
      if (confirmed != true) return;
      if (await viewModel.start()) onDone();
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: EisnGlassAppBar(title: l10n.planSetupTitle),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(Space.l).copyWith(
            top:
                MediaQuery.paddingOf(context).top +
                const EisnGlassAppBar(title: '').preferredSize.height +
                Space.l,
          ),
          children: [
            EisnSectionHeader(title: l10n.planSetupRunDaysTitle),
            Text(l10n.planSetupRunDaysHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: Space.m),
            Semantics(
              container: true,
              label: l10n.planSetupRunDaysLabel,
              child: Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                    EisnChip.filter(
                      key: ValueKey('run-day-$day'),
                      label: _weekdayName(context, day),
                      selected: state.runDays.contains(day),
                      onSelected: state.saving
                          ? null
                          : (_) => viewModel.toggle(day),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.m),
            Text(
              l10n.planSetupDaysSummary(state.runDays.length),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Space.xl),
            Text(l10n.planSetupStartNote, style: theme.textTheme.bodyMedium),
            const SizedBox(height: Space.m),
            EisnPrimaryButton(
              label: l10n.planSetupStart,
              onPressed: state.canStart ? start : null,
            ),
            if (state.saveFailed) ...[
              const SizedBox(height: Space.m),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.planSetupSaveError,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Short lowercase weekday name in the app's language. 2026-12-14 is a
/// Monday, so [weekday] counts from it.
String _weekdayName(BuildContext context, int weekday) {
  final monday = DateTime(2026, 12, 14);
  final date = monday.add(Duration(days: weekday - DateTime.monday));
  return DateFormat.E(
    Localizations.localeOf(context).toString(),
  ).format(date).toLowerCase();
}
