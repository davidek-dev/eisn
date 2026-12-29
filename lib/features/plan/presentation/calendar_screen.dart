import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/icons.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/home_week.dart';
import '../../run/data/run_providers.dart';
import '../../run/data/run_repository.dart';
import '../../run/domain/run_format.dart';
import '../data/plan_changes_store.dart';
import '../data/plan_settings_provider.dart';
import '../domain/day_plan.dart';
import '../domain/plan_changes.dart';
import '../domain/plan_date.dart';
import 'run_names.dart';
import 'selected_day.dart';
import 'training_ring.dart';
import 'week_view_model.dart';

/// The calendar: a month as a plain grid with a bar under every day whose
/// length is the length of the training, and the chosen day below it with
/// what can be done about it. The other view is a list of the next weeks.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({
    super.key,
    required this.onBack,
    required this.onOpenDay,
    required this.onStart,
    required this.onOpenRun,
  });

  final VoidCallback onBack;

  /// Opens the selected day with its intervals, routine and log.
  final VoidCallback onOpenDay;

  /// Starts today's training: the run, or the routine when [routine].
  final void Function({required bool routine}) onStart;
  final void Function(int id) onOpenRun;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  /// Months from the one of today.
  int _month = 0;
  bool _list = false;
  bool _moving = false;
  PlanDate? _picked;

  PlanDate get _today =>
      PlanDate.fromLocal(ref.read(nowProvider.select(startOfDay)));

  void _turn(int by) {
    final today = _today;
    setState(() {
      _month += by;
      _moving = false;
      final first = DateTime(today.year, today.month + _month);
      _picked = _month == 0 ? today : PlanDate(first.year, first.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final picked = _picked ?? ref.watch(selectedDayProvider) ?? today;
    final first = DateTime(today.year, today.month + _month);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: const EdgeInsets.fromLTRB(nightGutter, Space.m, nightGutter, 0),
      child: Column(
        children: [
          NightHead(
            title: _list
                ? l10n.calListTitle
                : (first.year == today.year ? DateFormat.MMMM() : DateFormat('MMM y'))
                      .format(first)
                      .toLowerCase(),
            actions: [
              if (!_list) ...[
                EisnIconButton(
                  icon: EisnGlyphs.chevronLeft,
                  label: l10n.calMonthBefore,
                  onPressed: () => _turn(-1),
                ),
                EisnIconButton(
                  icon: EisnGlyphs.chevronRight,
                  label: l10n.calMonthNext,
                  onPressed: () => _turn(1),
                ),
              ],
              EisnIconButton(
                icon: _list ? EisnIcons.plan : _listIcon,
                label: _list ? l10n.calShowMonth : l10n.calShowList,
                color: EisnNight.quiet,
                onPressed: () => setState(() {
                  _list = !_list;
                  _moving = false;
                }),
              ),
              EisnIconButton(
                icon: EisnGlyphs.close,
                label: l10n.commonClose,
                color: EisnNight.quiet,
                onPressed: widget.onBack,
              ),
            ],
          ),
          Expanded(
            child: _list
                ? _PlanList(
                    today: today,
                    bottom: bottom,
                    onPicked: (day) => setState(() {
                      _picked = day;
                      _list = false;
                      _month =
                          (day.year - today.year) * 12 +
                          day.month -
                          today.month;
                    }),
                  )
                : LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      padding: EdgeInsets.only(bottom: bottom + Space.m),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            box.maxHeight - bottom - Space.m,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _MonthGrid(
                              first: first,
                              today: today,
                              picked: picked,
                              moving: _moving,
                              onPicked: _pick,
                            ),
                            const SizedBox(height: Space.m),
                            _Day(
                              day: picked,
                              today: today,
                              moving: _moving,
                              onMoving: (on) => setState(() => _moving = on),
                              onStart: widget.onStart,
                              onOpenRun: widget.onOpenRun,
                              onOpenDay: () {
                                ref
                                    .read(selectedDayProvider.notifier)
                                    .select(picked);
                                widget.onOpenDay();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(PlanDate day) async {
    unawaited(HapticFeedback.selectionClick());
    final from = _picked ?? ref.read(selectedDayProvider) ?? _today;
    final move = _moving && canMove(from, day, _today, _goal);
    setState(() {
      _picked = day;
      _moving = false;
    });
    if (!move) return;
    final failed = AppLocalizations.of(context).calSaveFailed;
    try {
      await ref.read(planChangesStoreProvider.notifier).swap(from, day);
    } on Object {
      if (mounted) showEisnToast(context, message: failed);
    }
  }

  PlanDate? get _goal => ref.read(planSettingsProvider).endDate;
}

const _listIcon = EisnIconData(
  'list',
  ['M4 7L20 7M4 12L20 12M4 17L20 17'],
  style: EisnIconStyle.stroke,
  strokeWidth: 1.5,
);

/// Whether the training of [from] can swap places with [to]: both in the
/// same week, neither over, and not the goal day.
bool canMove(PlanDate from, PlanDate to, PlanDate today, PlanDate? goal) =>
    from != to &&
    from.addDays(1 - from.weekday) == to.addDays(1 - to.weekday) &&
    !from.isBefore(today) &&
    !to.isBefore(today) &&
    from != goal &&
    to != goal;

/// Weeks from the week of [today] to the week of [day].
int _weekOffset(PlanDate day, PlanDate today) =>
    today
        .addDays(1 - today.weekday)
        .daysUntil(day.addDays(1 - day.weekday)) ~/
    7;

int _minutes(DayPlan? day) =>
    day?.runWalk?.totalMinutes ?? day?.morningRoutine?.totalMinutes ?? 0;

class _MonthGrid extends ConsumerWidget {
  const _MonthGrid({
    required this.first,
    required this.today,
    required this.picked,
    required this.moving,
    required this.onPicked,
  });

  final DateTime first;
  final PlanDate today;
  final PlanDate picked;
  final bool moving;
  final ValueChanged<PlanDate> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = PlanDate(first.year, first.month, 1);
    final monday = start.addDays(1 - start.weekday);
    final length = DateTime(first.year, first.month + 1, 0).day;
    final rows = ((start.weekday - 1 + length) / 7).ceil();
    final goal = ref.watch(planSettingsProvider.select((s) => s.endDate));
    return Column(
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Text(
                    DateFormat.E()
                        .format(monday.addDays(i).toLocalDateTime())
                        .toLowerCase()
                        .substring(0, 2),
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: EisnType.plain(
                      EisnType.small,
                      color: EisnNight.quiet,
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var w = 0; w < rows; w++)
          Builder(
            builder: (context) {
              final offset = _weekOffset(monday.addDays(w * 7), today);
              final state = ref.watch(weekViewModelProvider(offset)).value;
              return Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    if (monday.addDays(w * 7 + i) case final day)
                      Expanded(
                        child: day.month != first.month
                            ? const SizedBox(height: 66)
                            : _Cell(
                                day: day,
                                plan: state?.week.days[i],
                                look: state == null
                                    ? HomeDayLook.coming
                                    : HomeDayLook.ofMarks(
                                        state.marksOn(day),
                                        day,
                                        today,
                                      ),
                                today: day == today,
                                goal: day == goal,
                                picked: day == picked,
                                target:
                                    moving && canMove(picked, day, today, goal),
                                onTap: () => onPicked(day),
                              ),
                      ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.day,
    required this.plan,
    required this.look,
    required this.today,
    required this.goal,
    required this.picked,
    required this.target,
    required this.onTap,
  });

  final PlanDate day;
  final DayPlan? plan;
  final HomeDayLook look;
  final bool today;
  final bool goal;
  final bool picked;

  /// The training being moved could go here.
  final bool target;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final run = plan?.runWalk;
    final minutes = _minutes(plan);
    final filled = today || goal;
    final width = run == null
        ? 8.0
        : math.min(38, 8 + (minutes - 20) * 0.85).toDouble();
    return Semantics(
      button: true,
      selected: picked,
      label: [
        DateFormat.MMMMEEEEd().format(day.toLocalDateTime()),
        if (goal) l10n.calGoalDay,
        if (minutes == 0)
          l10n.restDay
        else
          run == null ? l10n.homeRoutine : l10n.runShortName(run),
        if (minutes > 0)
          switch (look) {
            HomeDayLook.done => l10n.homeDayDone,
            HomeDayLook.missed => l10n.homeDayMissed,
            HomeDayLook.today => l10n.todayTitle,
            HomeDayLook.coming => l10n.homeDayPlanned,
          },
        if (target) l10n.calMoveHere,
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 66,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? ink.accent : null,
                  border: Border.all(
                    width: 1.6,
                    color: target
                        ? EisnNight.outline
                        : picked
                        ? EisnNight.text
                        : Colors.transparent,
                  ),
                ),
                child: SizedBox.square(
                  dimension: 36,
                  child: Center(
                    child: Text(
                      '${day.day}',
                      textScaler: TextScaler.noScaling,
                      style: EisnType.plain(
                        18,
                        weight: FontWeight.w400,
                        color: filled
                            ? ink.ground
                            : minutes == 0 && !picked
                            ? EisnNight.outline
                            : EisnNight.text,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              CustomPaint(
                size: const Size(42, 11),
                painter: _BarPainter(
                  width: minutes == 0 ? 0 : width,
                  fill: switch (look) {
                    HomeDayLook.done => run == null ? ink.rest : ink.calm,
                    HomeDayLook.today => ink.accent,
                    _ => null,
                  },
                  line: look == HomeDayLook.missed
                      ? EisnNight.missed
                      : EisnNight.outline,
                  dotted: look == HomeDayLook.missed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter({
    required this.width,
    required this.fill,
    required this.line,
    required this.dotted,
  });

  final double width;
  final Color? fill;
  final Color line;
  final bool dotted;

  @override
  void paint(Canvas canvas, Size size) {
    if (width <= 0) return;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: width,
        height: 8,
      ),
      const Radius.circular(4),
    );
    if (fill case final fill?) {
      canvas.drawRRect(rect, Paint()..color = fill);
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = line;
    if (!dotted) {
      canvas.drawRRect(rect, paint);
      return;
    }
    for (final metric in (Path()..addRRect(rect)).computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 4.5) {
        canvas.drawPath(metric.extractPath(at, at + 1.6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.width != width ||
      old.fill != fill ||
      old.line != line ||
      old.dotted != dotted;
}

/// The chosen day: what it is, how it is built, and what can be done.
class _Day extends ConsumerWidget {
  const _Day({
    required this.day,
    required this.today,
    required this.moving,
    required this.onMoving,
    required this.onStart,
    required this.onOpenRun,
    required this.onOpenDay,
  });

  final PlanDate day;
  final PlanDate today;
  final bool moving;
  final ValueChanged<bool> onMoving;
  final void Function({required bool routine}) onStart;
  final void Function(int id) onOpenRun;
  final VoidCallback onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final state = ref
        .watch(weekViewModelProvider(_weekOffset(day, today)))
        .value;
    if (state == null) return const SizedBox(height: 180);
    final plan = state.week.days[day.weekday - 1];
    final look = HomeDayLook.ofMarks(state.marksOn(day), day, today);
    final run = plan.runWalk;
    final minutes = _minutes(plan);
    final date = DateFormat('EEE d').format(day.toLocalDateTime());
    final when = switch (look) {
      HomeDayLook.today => l10n.todayTitle,
      _ when minutes == 0 || look == HomeDayLook.coming => date,
      HomeDayLook.done => '$date, ${l10n.homeDayDone}',
      _ => '$date, ${l10n.homeDayMissed}',
    };
    final stored = (ref.watch(runHistoryProvider).value ?? const <RunSummary>[])
        .where((r) => PlanDate.fromLocal(r.startedAt) == day)
        .firstOrNull;
    final changes =
        ref.watch(planChangesStoreProvider).value ?? PlanChanges.none;
    final goal = ref.watch(planSettingsProvider.select((s) => s.endDate));
    final monday = day.addDays(1 - day.weekday);
    final movable =
        minutes > 0 &&
        look != HomeDayLook.done &&
        [
          for (var i = 0; i < 7; i++) monday.addDays(i),
        ].any((other) => canMove(day, other, today, goal));
    final cut = changes.shorter.contains(day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenDay,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        when.toLowerCase(),
                        style: EisnType.plain(
                          EisnType.body,
                          color: switch (look) {
                            HomeDayLook.today => ink.accent,
                            HomeDayLook.done => ink.calm,
                            _ => EisnNight.quiet,
                          },
                        ),
                      ),
                      const SizedBox(height: Space.xxs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          moving
                              ? l10n.calMoveTo
                              : run != null
                              ? l10n.runShortName(run)
                              : minutes == 0
                              ? l10n.restDay
                              : l10n.homeRoutine,
                          style: EisnType.thin(EisnType.head),
                        ),
                      ),
                    ],
                  ),
                ),
                if (minutes > 0)
                  SizedBox(
                    width: 120,
                    child: NightValue(
                      '$minutes',
                      l10n.homeMinutes,
                      alignment: Alignment.centerRight,
                      size: EisnType.big,
                      unitSize: EisnType.body,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 30,
          child: CustomPaint(
            painter: StripPainter(plan: plan, look: look, ink: ink),
          ),
        ),
        const SizedBox(height: 14),
        if (moving)
          _small(l10n.calKeep, () => onMoving(false))
        else if (stored != null)
          Semantics(
            button: true,
            child: InkWell(
              onTap: () => onOpenRun(stored.id),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.calRunLine(
                          (stored.distanceMeters / 1000).toStringAsFixed(1),
                          formatRunPace(stored.paceSecPerKm),
                        ),
                        style: EisnType.plain(18),
                      ),
                    ),
                    EisnIcon(EisnGlyphs.chevronRight, color: ink.accent),
                  ],
                ),
              ),
            ),
          )
        else
          Row(
            children: [
              if (look == HomeDayLook.today && minutes > 0)
                Expanded(
                  flex: 2,
                  child: NightButton(
                    label: l10n.runLiveStart,
                    icon: EisnGlyphs.play,
                    color: ink.accent,
                    ink: ink.ground,
                    height: 52,
                    onPressed: () => onStart(routine: run == null),
                  ),
                )
              else if (look != HomeDayLook.coming || minutes == 0)
                Expanded(child: _small(l10n.homeOpenDay, onOpenDay)),
              if (movable) ...[
                if (look == HomeDayLook.today) const SizedBox(width: 10),
                Expanded(child: _small(l10n.calMove, () => onMoving(true))),
              ],
              if (run != null && look == HomeDayLook.coming) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _small(
                    cut ? l10n.calAsPlanned : l10n.calShorter,
                    () async {
                      try {
                        await ref
                            .read(planChangesStoreProvider.notifier)
                            .setShorter(day, shorter: !cut);
                      } on Object {
                        if (context.mounted) {
                          showEisnToast(context, message: l10n.calSaveFailed);
                        }
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }

  static Widget _small(String label, VoidCallback onPressed) => NightButton(
    label: label,
    color: EisnNight.raised,
    ink: EisnNight.text,
    height: 52,
    onPressed: onPressed,
  );
}

/// How a training is built: one block per part, running is tall.
class StripPainter extends CustomPainter {
  const StripPainter({
    required this.plan,
    required this.look,
    required this.ink,
  });

  final DayPlan plan;
  final HomeDayLook look;
  final Shades ink;

  @override
  void paint(Canvas canvas, Size size) {
    final run = plan.runWalk;
    final routine = plan.morningRoutine;
    if (run == null && routine == null) return;
    final parts = run != null
        ? ringPartsOf(run)
        : [
            for (var i = 0; i < 5; i++)
              (
                kind: RingKind.stretch,
                seconds: routine!.totalMinutes * 60 ~/ 5,
              ),
          ];
    final strong = switch (look) {
      HomeDayLook.today => ink.accent,
      HomeDayLook.done => ink.calm,
      HomeDayLook.missed => EisnNight.faint,
      HomeDayLook.coming => EisnNight.planned,
    };
    final low = look == HomeDayLook.today || look == HomeDayLook.done
        ? Color.lerp(strong, ink.ground, 0.6)!
        : EisnNight.dust;
    final total = parts.fold(0, (sum, p) => sum + p.seconds);
    // An hour fills the width; longer trainings are scaled to fit.
    final unit = size.width / math.max(total, 63 * 60);
    var x = 0.0;
    for (final p in parts) {
      final width = p.seconds * unit;
      final height = p.kind == RingKind.run ? size.height : size.height / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x + 1,
            size.height - height,
            math.max(1, width - 2),
            height,
          ),
          const Radius.circular(2.4),
        ),
        Paint()
          ..color = switch (p.kind) {
            RingKind.run => strong,
            RingKind.stretch => ink.rest,
            _ => low,
          },
      );
      x += width;
    }
  }

  @override
  bool shouldRepaint(StripPainter old) =>
      old.plan != plan || old.look != look || old.ink.accent != ink.accent;
}

/// This week and the next three as a list.
class _PlanList extends ConsumerWidget {
  const _PlanList({
    required this.today,
    required this.bottom,
    required this.onPicked,
  });

  final PlanDate today;
  final double bottom;
  final ValueChanged<PlanDate> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    return ListView(
      padding: EdgeInsets.only(bottom: bottom + Space.m),
      children: [
        for (var w = 0; w < 4; w++)
          if (ref.watch(weekViewModelProvider(w)).value case final state?) ...[
            Padding(
              padding: const EdgeInsets.only(top: Space.m, bottom: Space.s),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final t in [
                    switch (w) {
                      0 => l10n.calThisWeek,
                      1 => l10n.calNextWeek,
                      _ => l10n.calWeekFrom(
                        DateFormat.MMMd()
                            .format(state.week.monday.toLocalDateTime())
                            .toLowerCase(),
                      ),
                    },
                    l10n.calMinutes(
                      state.week.days.fold(0, (sum, d) => sum + _minutes(d)),
                    ),
                  ])
                    Flexible(
                      child: Text(
                        t,
                        style: EisnType.plain(
                          EisnType.small,
                          color: EisnNight.quiet,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (final day in state.week.days)
              if (HomeDayLook.ofMarks(state.marksOn(day.date), day.date, today)
                  case final look)
                Semantics(
                  button: true,
                  child: InkWell(
                    onTap: () => onPicked(day.date),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 62),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 34,
                            child: Text(
                              DateFormat.E()
                                  .format(day.date.toLocalDateTime())
                                  .toLowerCase()
                                  .substring(0, 2),
                              textScaler: TextScaler.noScaling,
                              style: EisnType.plain(
                                EisnType.small,
                                color: EisnNight.quiet,
                              ),
                            ),
                          ),
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: day.date == today
                                ? ink.accent
                                : Colors.transparent,
                            child: Text(
                              '${day.date.day}',
                              textScaler: TextScaler.noScaling,
                              style: EisnType.plain(
                                18,
                                color: day.date == today
                                    ? ink.ground
                                    : EisnNight.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  [
                                    if (day.runWalk case final run?)
                                      l10n.runShortName(run)
                                    else if (_minutes(day) == 0)
                                      l10n.restDay
                                    else
                                      l10n.homeRoutine,
                                    if (_minutes(day) > 0 &&
                                        look == HomeDayLook.done)
                                      l10n.homeDayDone,
                                    if (_minutes(day) > 0 &&
                                        look == HomeDayLook.missed)
                                      l10n.homeDayMissed,
                                  ].join(', '),
                                  style: EisnType.plain(
                                    18,
                                    color: look == HomeDayLook.missed
                                        ? EisnNight.quiet
                                        : EisnNight.text,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 12,
                                  width: 176,
                                  child: CustomPaint(
                                    painter: StripPainter(
                                      plan: day,
                                      look: look,
                                      ink: ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_minutes(day) > 0)
                            Text(
                              '${_minutes(day)}',
                              style: EisnType.dots(EisnType.row),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
      ],
    );
  }
}
