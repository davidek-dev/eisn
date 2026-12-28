import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../data/plan_settings_provider.dart';
import '../domain/plan_date.dart';
import '../domain/plan_week.dart';
import '../domain/week_plan.dart';
import 'selected_day.dart';
import 'week_days_row.dart';
import 'week_view_model.dart';

/// The week at the top of the plan tab. A tap on a day shows it below, a
/// swipe or the arrows move to other weeks without changing the day.
///
/// [onOpenWeek] and [onOpenMonth] open the bigger views; their buttons are
/// hidden when null.
class WeekStrip extends ConsumerStatefulWidget {
  const WeekStrip({super.key, this.onOpenWeek, this.onOpenMonth});

  final VoidCallback? onOpenWeek;
  final VoidCallback? onOpenMonth;

  @override
  ConsumerState<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends ConsumerState<WeekStrip> {
  /// Weeks from the current one.
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    final today = PlanDate.fromLocal(ref.read(nowProvider));
    _offset = _weeksTo(ref.read(selectedDayProvider) ?? today, today);
  }

  static int _weeksTo(PlanDate day, PlanDate today) =>
      (today.addDays(1 - today.weekday).daysUntil(day) / 7).floor();

  void _move(int weeks) => setState(() => _offset += weeks);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final thisMonday = today.addDays(1 - today.weekday);

    // A day picked elsewhere (month, back to today) brings its week along.
    ref.listen(selectedDayProvider, (_, next) {
      final offset = _weeksTo(next ?? today, today);
      if (offset != _offset) setState(() => _offset = offset);
    });
    final selected = ref.watch(selectedDayProvider) ?? today;

    final week = planWeekIndex(
      thisMonday.addDays(7 * _offset),
      week1Monday: ref.watch(planSettingsProvider).week1Monday,
    );
    final focus = ref.watch(weekViewModelProvider(_offset)).value?.week.focus;

    return Column(
      children: [
        Row(
          children: [
            EisnIconButton(
              icon: EisnGlyphs.chevronLeft,
              label: l10n.planWeekPrevious,
              onPressed: () => _move(-1),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  switch (focus) {
                    WeekFocus.deload => l10n.planCalendarWeekFocus(
                      l10n.planWeekTitle(week),
                      l10n.planWeekDeload,
                    ),
                    WeekFocus.taper => l10n.planCalendarWeekFocus(
                      l10n.planWeekTitle(week),
                      l10n.planCalendarTaper,
                    ),
                    _ => l10n.planWeekTitle(week),
                  },
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              ),
            ),
            EisnIconButton(
              icon: EisnGlyphs.chevronRight,
              label: l10n.planWeekNext,
              onPressed: () => _move(1),
            ),
          ],
        ),
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity != 0) _move(velocity < 0 ? 1 : -1);
          },
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.base),
            switchInCurve: Motion.enter,
            switchOutCurve: Motion.exit,
            child: WeekDaysRow(
              key: ValueKey(_offset),
              weekOffset: _offset,
              selected: selected,
              showWeekdays: true,
              onSelect: ref.read(selectedDayProvider.notifier).select,
            ),
          ),
        ),
        if (widget.onOpenWeek != null || widget.onOpenMonth != null)
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              if (widget.onOpenWeek case final onOpenWeek?)
                EisnButton(
                  label: l10n.planWeekOpen,
                  variant: EisnButtonVariant.text,
                  size: EisnButtonSize.small,
                  onPressed: onOpenWeek,
                ),
              if (widget.onOpenMonth case final onOpenMonth?)
                EisnButton(
                  label: l10n.planMonthOpen,
                  variant: EisnButtonVariant.text,
                  size: EisnButtonSize.small,
                  onPressed: onOpenMonth,
                ),
            ],
          ),
      ],
    );
  }
}
