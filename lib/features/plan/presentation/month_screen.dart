import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/day_mark.dart';
import '../domain/plan_date.dart';
import '../domain/week_plan.dart';
import 'selected_day.dart';
import 'week_days_row.dart';
import 'week_view_model.dart';

/// One month of the plan as a calendar: what is planned, done, skipped or
/// left open, and which weeks are lighter. A tap on a day shows it on the
/// plan tab and calls [onBack].
class MonthScreen extends ConsumerStatefulWidget {
  const MonthScreen({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  ConsumerState<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends ConsumerState<MonthScreen> {
  /// Months from [_opened].
  int _offset = 0;

  /// The day that was selected when the calendar opened; its month shows
  /// first.
  late final PlanDate _opened =
      ref.read(selectedDayProvider) ?? PlanDate.fromLocal(ref.read(nowProvider));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final selected = ref.watch(selectedDayProvider) ?? today;
    final selection = ref.read(selectedDayProvider.notifier);

    // DateTime rolls month 13 over into the next year.
    final first = PlanDate.fromLocal(
      DateTime(_opened.year, _opened.month + _offset),
    );
    final last = PlanDate.fromLocal(DateTime(first.year, first.month + 1, 0));
    final thisMonday = today.addDays(1 - today.weekday);
    final firstWeek = (thisMonday.daysUntil(first) / 7).floor();
    final lastWeek = (thisMonday.daysUntil(last) / 7).floor();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        Space.l,
        Space.l,
        Space.l + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: EisnButton(
            label: l10n.planWeekBack,
            variant: EisnButtonVariant.text,
            size: EisnButtonSize.small,
            onPressed: () {
              selection.showToday();
              widget.onBack();
            },
          ),
        ),
        Row(
          children: [
            EisnIconButton(
              icon: EisnGlyphs.chevronLeft,
              label: l10n.planMonthPrevious,
              onPressed: () => setState(() => _offset--),
            ),
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  DateFormat.yMMMM()
                      .format(first.toLocalDateTime())
                      .toLowerCase(),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            EisnIconButton(
              icon: EisnGlyphs.chevronRight,
              label: l10n.planMonthNext,
              onPressed: () => setState(() => _offset++),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      DateFormat.E()
                          .format(thisMonday.addDays(i).toLocalDateTime())
                          .toLowerCase(),
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.xs),
        for (var week = firstWeek; week <= lastWeek; week++) ...[
          WeekDaysRow(
            key: ValueKey(week),
            weekOffset: week,
            selected: selected,
            month: first.month,
            onSelect: (day) {
              selection.select(day);
              widget.onBack();
            },
          ),
          _WeekNote(weekOffset: week),
        ],
        const SizedBox(height: Space.l),
        const _Legend(),
      ],
    );
  }
}

/// Names a lighter week under its row; nothing for a normal week.
class _WeekNote extends ConsumerWidget {
  const _WeekNote({required this.weekOffset});

  final int weekOffset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(weekViewModelProvider(weekOffset));
    final note = state.hasError
        ? l10n.planWeekLoadError
        : switch (state.value?.week.focus) {
            WeekFocus.deload => l10n.planWeekDeload,
            WeekFocus.taper => l10n.planCalendarTaper,
            _ => null,
          };
    if (note == null) return const SizedBox(height: Space.xs);
    return Padding(
      padding: const EdgeInsets.only(left: Space.s, bottom: Space.s),
      child: Text(note, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

/// What the marks mean.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.labelSmall;
    return Wrap(
      spacing: Space.l,
      runSpacing: Space.s,
      children: [
        for (final (mark, label) in [
          (
            const DayMark(DayMarkKind.run, DayMarkStatus.planned),
            l10n.planCalendarRun,
          ),
          (
            const DayMark(DayMarkKind.routine, DayMarkStatus.planned),
            l10n.planCalendarLegendOther,
          ),
          (
            const DayMark(DayMarkKind.run, DayMarkStatus.done),
            l10n.planCalendarDone,
          ),
          (
            const DayMark(DayMarkKind.run, DayMarkStatus.skipped),
            l10n.planCalendarSkipped,
          ),
          (
            const DayMark(DayMarkKind.run, DayMarkStatus.open),
            l10n.planCalendarOpen,
          ),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DayMarkIcon(mark: mark),
              const SizedBox(width: Space.xs),
              Flexible(child: Text(label, style: style)),
            ],
          ),
      ],
    );
  }
}
