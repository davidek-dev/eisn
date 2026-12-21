import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../data/calendar_sync_service.dart';
import 'calendar_sync_provider.dart';
import 'calendar_sync_view_model.dart';

/// The calendar part of the settings screen: the switch, which calendar
/// the events go into, the start time of the sessions and what the sync
/// does. Off until the user switches it on; the permission is asked then.
class CalendarSyncSection extends ConsumerWidget {
  const CalendarSyncSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(calendarSyncViewModelProvider);

    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnSectionHeader(title: l10n.calendarTitle),
          switch (state) {
            AsyncValue(:final value?) => _Content(state: value),
            AsyncError() => Text(
              l10n.calendarLoadError,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            _ => const EisnSkeleton(height: Sizes.tapTarget),
          },
        ],
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.state});

  final CalendarSyncState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final body = Theme.of(context).textTheme.bodyMedium;
    final viewModel = ref.read(calendarSyncViewModelProvider.notifier);
    final settings = state.settings;
    final result = ref.watch(calendarSyncProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EisnSwitch(
          label: l10n.calendarSwitchLabel,
          value: settings.enabled,
          onChanged: viewModel.setEnabled,
        ),
        const SizedBox(height: Space.s),
        Text(l10n.calendarExplanation, style: body),
        if (state.accessDenied) ...[
          const SizedBox(height: Space.m),
          Text(l10n.calendarDenied, style: body),
          const SizedBox(height: Space.s),
          EisnSecondaryButton(
            label: l10n.calendarOpenSettings,
            onPressed: viewModel.openAppSettings,
          ),
        ],
        if (settings.enabled && state.hasAccess) ...[
          const SizedBox(height: Space.l),
          Text(l10n.calendarPickerTitle, style: body),
          const SizedBox(height: Space.s),
          if (state.writableCalendars.isEmpty)
            Text(l10n.calendarNoCalendars, style: body)
          else
            Semantics(
              container: true,
              label: l10n.calendarPickerLabel,
              child: Column(
                children: [
                  for (final calendar in state.writableCalendars)
                    EisnRadio<String>(
                      value: calendar.id,
                      groupValue: settings.calendarId ?? '',
                      onChanged: viewModel.chooseCalendar,
                      label: calendar.accountName == null
                          ? calendar.name
                          : '${calendar.name} (${calendar.accountName})',
                    ),
                ],
              ),
            ),
          const SizedBox(height: Space.s),
          EisnSecondaryButton(
            label: l10n.calendarCreateLocal,
            onPressed: viewModel.createLocalCalendar,
          ),
          const SizedBox(height: Space.m),
          EisnListTile(
            title: l10n.calendarStartTime,
            subtitle: _format(settings.startMinutes),
            showChevron: true,
            onTap: () => _pickTime(context, viewModel, settings.startMinutes),
          ),
          if (result?.problem == SyncProblem.calendarUnavailable) ...[
            const SizedBox(height: Space.s),
            Text(l10n.calendarCalendarGone, style: body),
          ],
          if (result != null && result.failed > 0) ...[
            const SizedBox(height: Space.s),
            Text(l10n.calendarSyncFailed(result.failed), style: body),
          ],
        ],
      ],
    );
  }

  static String _format(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  Future<void> _pickTime(
    BuildContext context,
    CalendarSyncViewModel viewModel,
    int minutes,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    await HapticFeedback.selectionClick();
    await viewModel.setStartMinutes(picked.hour * 60 + picked.minute);
  }
}
