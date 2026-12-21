import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/plan_date.dart';
import '../domain/running_goal.dart';
import 'plan_setup_view_model.dart';

/// Location of the plan setup screen in the app router.
const planSetupPath = '/plan-setup';

/// Plan setup: the weekdays with a run, the distance and the end of the
/// plan. Starting the plan makes the choice the plan and begins the
/// run/walk progression again today (EIS-51, EIS-64).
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

    Future<void> pickDate() async {
      final today = state.start.toLocalDateTime();
      final picked = await showDatePicker(
        context: context,
        initialDate: state.targetDate?.toLocalDateTime() ?? today,
        firstDate: today,
        lastDate: today.add(const Duration(days: 365 * 3)),
      );
      if (picked != null) viewModel.setTargetDate(PlanDate.fromLocal(picked));
    }

    final locale = Localizations.localeOf(context).toString();
    String date(PlanDate d) =>
        DateFormat.yMMMEd(locale).format(d.toLocalDateTime());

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
            EisnSectionHeader(title: l10n.planSetupDistanceTitle),
            Text(l10n.planSetupDistanceHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: Space.m),
            Semantics(
              container: true,
              label: l10n.planSetupDistanceLabel,
              child: Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final distance in RaceDistance.values)
                    EisnChip.filter(
                      key: ValueKey('distance-${distance.name}'),
                      label: _distanceName(l10n, distance),
                      selected: state.distance == distance,
                      onSelected: state.saving
                          ? null
                          : (_) => viewModel.selectDistance(distance),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.xl),
            EisnSectionHeader(title: l10n.planSetupLengthTitle),
            EisnSegmentedControl<PlanEndMode>(
              segments: [
                EisnSegment(
                  value: PlanEndMode.weeks,
                  label: l10n.planSetupModeWeeks,
                ),
                EisnSegment(
                  value: PlanEndMode.date,
                  label: l10n.planSetupModeDate,
                ),
              ],
              selected: state.mode,
              onChanged: state.saving ? null : viewModel.selectMode,
            ),
            const SizedBox(height: Space.m),
            if (state.mode == PlanEndMode.weeks) ...[
              Text(
                l10n.planSetupWeeksHint(
                  state.limits.minWeeks,
                  state.limits.maxWeeks,
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  EisnStepper(
                    value: state.weeks,
                    min: state.limits.minWeeks,
                    max: state.limits.maxWeeks,
                    label: l10n.planSetupWeeksLabel,
                    onChanged: state.saving ? null : viewModel.setWeeks,
                  ),
                  const SizedBox(width: Space.m),
                  Flexible(
                    child: Text(
                      l10n.planSetupWeeksValue(state.weeks),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ] else ...[
              Text(l10n.planSetupDateHint, style: theme.textTheme.bodyMedium),
              const SizedBox(height: Space.m),
              EisnSecondaryButton(
                label: state.targetDate == null
                    ? l10n.planSetupPickDate
                    : date(state.targetDate!),
                onPressed: state.saving ? null : pickDate,
              ),
              if (state.dateTooEarly) ...[
                const SizedBox(height: Space.m),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.planSetupDateTooEarly(
                      state.limits.minWeeks,
                      date(state.earliestDate),
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ],
            if (state.endDate != null && !state.dateTooEarly) ...[
              const SizedBox(height: Space.m),
              Text(
                l10n.planSetupEnds(date(state.endDate!)),
                style: theme.textTheme.bodyMedium,
              ),
            ],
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

String _distanceName(AppLocalizations l10n, RaceDistance distance) =>
    switch (distance) {
      RaceDistance.fiveKm => l10n.planDistance5k,
      RaceDistance.tenKm => l10n.planDistance10k,
      RaceDistance.halfMarathon => l10n.planDistanceHalf,
      RaceDistance.marathon => l10n.planDistanceMarathon,
    };
