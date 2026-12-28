import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../calendar/presentation/calendar_conflict_hint.dart';
import '../domain/day_plan.dart';
import '../domain/plan_date.dart';
import '../domain/run_walk_plan.dart';
import '../domain/week_plan.dart';
import 'selected_day.dart';
import 'week_view_model.dart';

/// Seven days at a glance: planned and done minutes, the focus of the week
/// and a marker on deload weeks. A tap on a day shows it on the plan tab,
/// where it can be logged. [onBack] returns there.
class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  ConsumerState<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends ConsumerState<WeekScreen> {
  /// Weeks from the current one; negative shows earlier weeks.
  int _offset = 0;

  /// The last week that loaded, shown while the next one loads so the
  /// screen does not blank on every tap.
  WeekState? _last;

  void _openDay(PlanDate day) {
    ref.read(selectedDayProvider.notifier).select(day);
    widget.onBack?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final week = ref.watch(weekViewModelProvider(_offset));
    if (week.value case final value?) _last = value;
    // A failed reload keeps the old value in Riverpod 3, so the error has
    // to win over it. While a retry loads, the old week shows again.
    final failed = week.hasError && !week.isLoading;
    final shown = failed ? null : week.value ?? (week.isLoading ? _last : null);
    final stale = week.value == null && shown != null;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        Space.l,
        Space.l,
        Space.l + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (widget.onBack case final onBack?)
          Align(
            alignment: Alignment.centerLeft,
            child: EisnButton(
              label: l10n.planWeekBack,
              variant: EisnButtonVariant.text,
              size: EisnButtonSize.small,
              onPressed: () {
                ref.read(selectedDayProvider.notifier).showToday();
                onBack();
              },
            ),
          ),
        // Always shown, so a failed week can be left again.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            EisnButton(
              label: l10n.planWeekPrevious,
              variant: EisnButtonVariant.text,
              size: EisnButtonSize.small,
              onPressed: () => setState(() => _offset--),
            ),
            EisnButton(
              label: l10n.planWeekNext,
              variant: EisnButtonVariant.text,
              size: EisnButtonSize.small,
              onPressed: () => setState(() => _offset++),
            ),
          ],
        ),
        if (shown != null && stale)
          // The old week stays while the next one loads. Screen readers
          // hear that it loads instead of the old title.
          Semantics(
            liveRegion: true,
            label: l10n.planWeekLoading,
            child: ExcludeSemantics(
              child: _WeekContent(state: shown, onOpenDay: null),
            ),
          )
        else if (shown != null)
          _WeekContent(state: shown, onOpenDay: _openDay)
        else if (failed)
          Padding(
            padding: const EdgeInsets.only(top: Space.xl),
            child: Text(
              l10n.planWeekLoadError,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          const _WeekSkeleton(),
      ],
    );
  }
}

class _WeekSkeleton extends StatelessWidget {
  const _WeekSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).planWeekLoading,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnSkeleton(width: Space.xxxl + Space.xl),
          SizedBox(height: Space.xl),
          EisnSkeleton(height: Space.xxxl),
          SizedBox(height: Space.m),
          EisnSkeleton(height: Space.xxl),
          SizedBox(height: Space.m),
          EisnSkeleton(height: Space.xxl),
        ],
      ),
    );
  }
}

class _WeekContent extends StatelessWidget {
  const _WeekContent({required this.state, required this.onOpenDay});

  final WeekState state;

  /// Shows a day on the plan tab. Null while the next week loads.
  final ValueChanged<PlanDate>? onOpenDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final week = state.week;
    final range = DateFormat.MMMMd();
    final focus = week.focus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.m,
          children: [
            Semantics(
              header: true,
              // Announces the new week when the title changes.
              liveRegion: true,
              child: Text(
                l10n.planWeekTitle(week.weekIndex),
                style: text.headlineMedium,
              ),
            ),
            if (week.isDeload) EisnBadge(label: l10n.planWeekDeload),
          ],
        ),
        Text(
          l10n.planWeekRange(
            range.format(week.monday.toLocalDateTime()).toLowerCase(),
            range.format(week.days.last.date.toLocalDateTime()).toLowerCase(),
          ),
          style: text.bodyMedium,
        ),
        const SizedBox(height: Space.s),
        EisnMetricTile(
          value: '${state.doneMinutes}',
          unit: l10n.planWeekMinutesOf(state.plannedMinutes),
          label: l10n.planWeekVolumeLabel,
          progress: state.progress,
        ),
        if (focus != null) ...[
          const SizedBox(height: Space.m),
          Text(l10n.planWeekFocusLabel, style: text.labelSmall),
          Text(switch (focus) {
            WeekFocus.build => l10n.planWeekFocusBuild,
            WeekFocus.deload => l10n.planWeekFocusDeload,
            WeekFocus.taper => l10n.planWeekFocusTaper,
          }, style: text.bodyLarge),
        ],
        const SizedBox(height: Space.l),
        EisnCard(
          padding: const EdgeInsets.symmetric(vertical: Space.s),
          child: Column(
            children: [
              for (final day in week.days) ...[
                _DayRow(
                  state: state,
                  day: day,
                  onOpen: switch (onOpenDay) {
                    null => null,
                    final open => () => open(day.date),
                  },
                ),
                CalendarConflictHint(monday: week.monday, day: day.date),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One day: weekday and date, what is planned and whether it is done.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.state,
    required this.day,
    required this.onOpen,
  });

  final WeekState state;
  final DayPlan day;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = day.date;
    final others = state.otherSessionsOn(date);

    final run = day.runWalk;
    final planned = <String>[
      if (run != null)
        l10n.planWeekDayRun(switch (run.kind) {
          RunWalkKind.main => l10n.planRunMain,
          RunWalkKind.easy => l10n.planRunEasy,
        }, run.totalMinutes)
      else if (day.isRestDay)
        l10n.restDay
      else if (day.phase == PlanPhase.beforeStart)
        l10n.planNotStartedTitle
      else
        l10n.planEndedTitle,
      for (final s in others)
        s.plannedMinutes == null
            ? s.title
            : l10n.planWeekSessionMinutes(s.title, s.plannedMinutes!),
    ];

    // A day is done when everything on it is done.
    final hasSomething = run != null || others.isNotEmpty;
    final allDone =
        (run == null || state.isRunDone(date)) &&
        others.every((s) => s.isCompleted);
    final rowState = !hasSomething
        ? EisnSessionState.rest
        : allDone
        ? EisnSessionState.done
        : run != null &&
              !state.isRunDone(date) &&
              state.skipped.contains(date)
        ? EisnSessionState.skipped
        : EisnSessionState.planned;

    return EisnSessionRow(
      title: _dayLabel(date),
      subtitle: planned.join(l10n.planWeekDaySeparator),
      state: rowState,
      onChanged: null,
      onOpen: onOpen,
      trailing: date == state.today
          ? EisnBadge(label: l10n.planWeekToday, accent: true)
          : null,
    );
  }

  String _dayLabel(PlanDate date) =>
      DateFormat.MMMEd().format(date.toLocalDateTime()).toLowerCase();
}
