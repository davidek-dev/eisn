import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/glyphs.dart';
import '../../../core/design/icons.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/typography.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../data/plan_settings_provider.dart';
import '../domain/day_mark.dart';
import '../domain/plan_date.dart';
import 'week_view_model.dart';

/// Seven day cells, Monday to Sunday: the number of the day and a mark for
/// everything planned or done on it. The week strip shows one of these, the
/// month view one per week.
///
/// The numbers show at once, the marks when the week has loaded.
class WeekDaysRow extends ConsumerWidget {
  const WeekDaysRow({
    required this.weekOffset,
    required this.selected,
    required this.onSelect,
    this.showWeekdays = false,
    this.month,
    super.key,
  });

  /// Weeks from the current one, as in [weekViewModelProvider].
  final int weekOffset;

  /// The day the plan tab shows, highlighted.
  final PlanDate selected;
  final ValueChanged<PlanDate> onSelect;

  /// Puts the weekday above every number.
  final bool showWeekdays;

  /// Days outside this month (1 to 12) are muted. Null mutes none.
  final int? month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final monday = today.addDays(1 - today.weekday + 7 * weekOffset);
    final state = ref.watch(weekViewModelProvider(weekOffset)).value;
    final goal = ref.watch(planSettingsProvider.select((s) => s.endDate));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _DayCell(
              day: monday.addDays(i),
              marks: state?.marksOn(monday.addDays(i)) ?? const [],
              isToday: monday.addDays(i) == today,
              isGoal: monday.addDays(i) == goal,
              isSelected: monday.addDays(i) == selected,
              muted: month != null && monday.addDays(i).month != month,
              showWeekday: showWeekdays,
              onTap: () => onSelect(monday.addDays(i)),
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.marks,
    required this.isToday,
    required this.isGoal,
    required this.isSelected,
    required this.muted,
    required this.showWeekday,
    required this.onTap,
  });

  final PlanDate day;
  final List<DayMark> marks;
  final bool isToday;
  final bool isGoal;
  final bool isSelected;
  final bool muted;
  final bool showWeekday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = day.toLocalDateTime();
    final spoken = [
      DateFormat.MMMMEEEEd().format(date).toLowerCase(),
      if (isToday) l10n.planWeekToday,
      if (isGoal) l10n.planCalendarGoalDay,
      for (final mark in marks) l10n.dayMarkText(mark),
    ].join(', ');

    void tap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: spoken,
      excludeSemantics: true,
      onTap: tap,
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(Radii.m),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isSelected ? scheme.outlineVariant : null,
            borderRadius: BorderRadius.circular(Radii.m),
            // The goal day of the plan keeps a ring, also when selected.
            border: Border.all(
              color: isGoal ? scheme.primary : Colors.transparent,
              width: Sizes.controlStroke,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: Space.xs,
                horizontal: Space.xxs,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (showWeekday)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateFormat.E().format(date).toLowerCase(),
                        style: theme.textTheme.labelSmall!.copyWith(
                          color: isSelected ? scheme.onSurface : null,
                        ),
                      ),
                    ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${day.day}',
                      style: NumberTheme.of(context).small.copyWith(
                        color: isToday
                            ? scheme.primary
                            : muted
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xxs),
                  SizedBox(
                    height: Sizes.calendarMark,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final (i, mark) in marks.indexed) ...[
                          if (i > 0) const SizedBox(width: Space.xxs),
                          DayMarkIcon(mark: mark),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mark itself. The shape carries the meaning, the colour only helps:
/// a dot for a run, a ring for other training, a tick when it is done and a
/// dash when it was skipped. Muted when a past day was left open.
class DayMarkIcon extends StatelessWidget {
  const DayMarkIcon({required this.mark, super.key});

  final DayMark mark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    switch (mark.status) {
      case DayMarkStatus.done:
        return EisnIcon(
          EisnGlyphs.check,
          color: scheme.secondary,
          size: Sizes.calendarMark,
        );
      case DayMarkStatus.skipped:
        return EisnIcon(
          EisnGlyphs.minus,
          color: scheme.onSurfaceVariant,
          size: Sizes.calendarMark,
        );
      case DayMarkStatus.planned || DayMarkStatus.open:
        final color = mark.status == DayMarkStatus.open
            ? scheme.onSurfaceVariant
            : scheme.secondary;
        final filled = mark.kind == DayMarkKind.run;
        return SizedBox.square(
          dimension: Sizes.calendarDot,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? color : null,
              border: filled
                  ? null
                  : Border.all(color: color, width: Sizes.controlStroke),
            ),
          ),
        );
    }
  }
}

/// Texts of the calendar marks.
extension DayMarkTexts on AppLocalizations {
  String dayMarkText(DayMark mark) => planCalendarMark(
    switch (mark.kind) {
      DayMarkKind.run => planCalendarRun,
      DayMarkKind.routine => planSectionMorningRoutine,
      DayMarkKind.other => planCalendarOther,
    },
    switch (mark.status) {
      DayMarkStatus.planned => planCalendarPlanned,
      DayMarkStatus.open => planCalendarOpen,
      DayMarkStatus.done => planCalendarDone,
      DayMarkStatus.skipped => planCalendarSkipped,
    },
  );
}
