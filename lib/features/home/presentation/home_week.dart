import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/ink.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/day_mark.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/presentation/run_names.dart';
import '../../plan/presentation/selected_day.dart';
import '../../plan/presentation/today_view_model.dart';
import '../../plan/presentation/week_view_model.dart';

/// How a day is coloured: by whether it is over and what was done.
enum HomeDayLook {
  today,
  done,
  missed,
  coming;

  static HomeDayLook of(DayState day) {
    final routine = day.plan.morningRoutine;
    final done = day.plan.runWalk != null
        ? day.isRunDone
        : (routine != null &&
                  routine.exercises.every(
                    (d) => day.checkedExercises.contains(d.exercise),
                  )) ||
              day.sessions.any((s) => s.isCompleted);
    if (done) return HomeDayLook.done;
    return switch (day.relation) {
      DayRelation.today => HomeDayLook.today,
      DayRelation.past => HomeDayLook.missed,
      DayRelation.upcoming => HomeDayLook.coming,
    };
  }

  /// The look of a day in a week, from its marks.
  static HomeDayLook ofMarks(
    List<DayMark> marks,
    PlanDate day,
    PlanDate today,
  ) {
    final lead = marks.firstOrNull;
    if (lead?.status == DayMarkStatus.done ||
        marks.any(
          (m) =>
              m.kind == DayMarkKind.other && m.status == DayMarkStatus.done,
        )) {
      return HomeDayLook.done;
    }
    if (day == today) return HomeDayLook.today;
    return day.isBefore(today) ? HomeDayLook.missed : HomeDayLook.coming;
  }
}

/// Seven circles for this week. Bigger is longer, filled is done, a ring is
/// still to come, a dotted ring was missed.
class HomeWeek extends ConsumerWidget {
  const HomeWeek({super.key, this.onPicked});

  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(weekViewModelProvider(0)).value;
    if (state == null) return const SizedBox(height: 76);
    final selected = ref.watch(selectedDayProvider) ?? state.today;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13),
      child: Row(
        children: [
          for (final day in state.week.days)
            Expanded(
              child: _WeekDay(
                day: day,
                look: HomeDayLook.ofMarks(
                  state.marksOn(day.date),
                  day.date,
                  state.today,
                ),
                today: day.date == state.today,
                selected: day.date == selected,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref.read(selectedDayProvider.notifier).select(day.date);
                  onPicked?.call();
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.day,
    required this.look,
    required this.today,
    required this.selected,
    required this.onTap,
  });

  final DayPlan day;
  final HomeDayLook look;
  final bool today;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final date = day.date.toLocalDateTime();
    final run = day.runWalk;
    final empty = run == null && day.morningRoutine == null;
    final radius = run == null
        ? 5.5
        : math.min(17, 5 + run.totalMinutes / 11).toDouble();
    return Semantics(
      button: true,
      selected: selected,
      label: [
        DateFormat.MMMMEEEEd().format(date),
        if (run != null)
          l10n.runShortName(run)
        else if (empty)
          l10n.restDay
        else
          l10n.homeRoutine,
        switch (look) {
          HomeDayLook.done => l10n.homeDayDone,
          HomeDayLook.missed when !empty => l10n.homeDayMissed,
          HomeDayLook.today => l10n.todayTitle,
          _ => l10n.homeDayPlanned,
        },
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? EisnNight.raised : null,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 2),
            child: Column(
              children: [
                FittedBox(
                  child: Text(
                    DateFormat.E().format(date).toLowerCase().substring(0, 2),
                    style: EisnType.plain(
                      EisnType.small,
                      color: today
                          ? ink.accent
                          : selected
                          ? EisnNight.text
                          : EisnNight.quiet,
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: 40,
                  child: CustomPaint(
                    painter: DayDotPainter(
                      radius: empty ? 2.2 : radius,
                      fill: empty
                          ? EisnNight.faint
                          : switch (look) {
                              HomeDayLook.done =>
                                run == null ? ink.rest : ink.secondary,
                              HomeDayLook.today => ink.accent,
                              _ => null,
                            },
                      line: run == null ? ink.rest : EisnNight.outline,
                      dotted: look == HomeDayLook.missed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A filled circle, or its outline, dotted when a day was missed.
class DayDotPainter extends CustomPainter {
  const DayDotPainter({
    required this.radius,
    required this.fill,
    required this.line,
    required this.dotted,
  });

  final double radius;
  final Color? fill;
  final Color line;
  final bool dotted;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    if (fill case final fill?) {
      canvas.drawCircle(center, radius, Paint()..color = fill);
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = line;
    if (!dotted) {
      canvas.drawCircle(center, radius, paint);
      return;
    }
    final rect = Rect.fromCircle(center: center, radius: radius);
    final count = math.max(6, (radius * math.pi / 3).round());
    final step = math.pi * 2 / count;
    for (var i = 0; i < count; i++) {
      canvas.drawArc(rect, i * step, step * 0.34, false, paint);
    }
  }

  @override
  bool shouldRepaint(DayDotPainter old) =>
      old.radius != radius ||
      old.fill != fill ||
      old.line != line ||
      old.dotted != dotted;
}
