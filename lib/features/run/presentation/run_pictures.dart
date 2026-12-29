import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/dots.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/home_history.dart';
import '../../home/presentation/home_screen.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/presentation/run_names.dart';
import '../data/run_providers.dart';
import '../data/run_repository.dart';
import '../domain/run_format.dart';
import 'run_tab.dart';

/// Parts of the day a run can start in.
enum DayPart {
  morning(4, 11),
  noon(11, 16),
  evening(16, 28);

  const DayPart(this.from, this.to);

  final int from;
  final int to;

  static DayPart of(DateTime time) {
    final hour = time.hour < 4 ? time.hour + 24 : time.hour;
    return values.firstWhere((p) => hour >= p.from && hour < p.to);
  }
}

/// A clock of 24 hours. Every run sits at its hour, further out means it
/// felt better.
class BestHourScreen extends ConsumerStatefulWidget {
  const BestHourScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<BestHourScreen> createState() => _BestHourScreenState();
}

class _BestHourScreenState extends ConsumerState<BestHourScreen> {
  DayPart? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final runs = ref.watch(runHistoryProvider).value ?? const <RunSummary>[];
    final feels = ref.watch(runFeelsProvider).value ?? const <int, int>{};
    double? feelOf(DayPart part) {
      final values = [
        for (final r in runs)
          if (DayPart.of(r.startedAt.toLocal()) == part) ?feels[r.id],
      ];
      return values.isEmpty
          ? null
          : values.reduce((a, b) => a + b) / values.length;
    }

    var best = DayPart.evening;
    for (final p in DayPart.values) {
      if ((feelOf(p) ?? 0) > (feelOf(best) ?? 0)) best = p;
    }
    final part = _picked ?? best;
    final mine = [
      for (final r in runs)
        if (DayPart.of(r.startedAt.toLocal()) == part) r,
    ];
    final meters = mine.fold(0.0, (s, r) => s + r.distanceMeters);
    final seconds = mine.fold(0, (s, r) => s + r.movingTime.inSeconds);
    final feel = feelOf(part);

    (double, double) at(double hour, double radius) {
      final a = hour / 24 * math.pi * 2 - math.pi / 2;
      return (174 + math.cos(a) * radius, 174 + math.sin(a) * radius);
    }

    return RunPage(
      title: l10n.hourTitle,
      onBack: widget.onBack,
      children: [
        if (feels.isEmpty) ...[
          Text(l10n.hourEmpty, style: EisnType.plain(EisnType.body)),
          const SizedBox(height: Space.m),
        ],
        DotPicture(
          size: const Size.square(348),
          label: l10n.hourPicture(l10n.dayPart(part.name)),
          before: (canvas) => canvas.drawArc(
            Rect.fromCircle(center: const Offset(174, 174), radius: 104),
            part.from / 24 * math.pi * 2 - math.pi / 2,
            (part.to - part.from) / 24 * math.pi * 2,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 84
              ..color = ink.calmGround,
          ),
          dots: [
            for (var h = 0; h < 48; h++)
              if (at(h / 2, 158) case (final x, final y))
                Dot(
                  x,
                  y,
                  h % 12 == 0 ? 4 : 1.6,
                  h % 12 == 0 ? EisnNight.quiet : EisnNight.faint,
                ),
            for (final r in runs)
              if (r.startedAt.toLocal() case final time)
                if (at(
                      time.hour + time.minute / 60,
                      62 + ((feels[r.id] ?? 5) - 1) * 9.4,
                    )
                    case (final x, final y))
                  Dot(
                    x,
                    y,
                    DayPart.of(time) == part ? 7 : 4.5,
                    DayPart.of(time) == part ? ink.accent : ink.accentLow,
                  ),
          ],
          child: Text(
            feel == null ? '-' : feel.toStringAsFixed(1),
            textScaler: TextScaler.noScaling,
            style: EisnType.dots(38),
          ),
        ),
        const SizedBox(height: Space.l),
        Row(
          children: [
            for (final p in DayPart.values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: p == part,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _picked = p),
                    child: Container(
                      alignment: Alignment.center,
                      constraints: const BoxConstraints(
                        minHeight: Sizes.tapTarget,
                      ),
                      decoration: BoxDecoration(
                        color: p == part ? EisnNight.raised : null,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        l10n.dayPart(p.name),
                        style: EisnType.plain(
                          EisnType.body,
                          color: p == part ? EisnNight.text : EisnNight.quiet,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        Row(
          children: [
            Expanded(child: NightStat('${mine.length}', l10n.hourRuns)),
            Expanded(
              child: NightStat(
                formatRunPace(meters < 10 ? null : seconds / meters * 1000),
                l10n.runPerKm,
              ),
            ),
            Expanded(
              child: NightStat(
                feel == null ? '-' : feel.toStringAsFixed(1),
                l10n.togetherFeel,
                color: ink.accent,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The whole plan as one winding path of days, from the first walk to the
/// goal. Drag to look at a week.
class WayScreen extends ConsumerStatefulWidget {
  const WayScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<WayScreen> createState() => _WayScreenState();
}

class _WayScreenState extends ConsumerState<WayScreen> {
  int? _picked;

  static const _rows = 8;
  static const _height = 64.0;
  static const _left = 40.0;
  static const _right = 308.0;

  /// Length of the whole path and the point after [way] of it.
  static const _row = (_right - _left) + math.pi * _height / 2;
  static const _length =
      _rows * (_right - _left) + (_rows - 1) * math.pi * _height / 2;

  static Offset _at(double way) {
    final k = math.min(_rows - 1, way ~/ _row);
    final t = way - k * _row;
    final y = 486 - k * _height;
    final right = k.isEven;
    if (t <= _right - _left) return Offset(right ? _left + t : _right - t, y);
    const r = _height / 2;
    final a = (t - (_right - _left)) / r;
    return Offset(
      right ? _right + math.sin(a) * r : _left - math.sin(a) * r,
      y - r + math.cos(a) * r,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final settings = ref.watch(planSettingsProvider);
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final done = ref.watch(trainedDaysProvider).value ?? const {};
    final first = settings.runWalkStart;
    final monday = first.addDays(1 - first.weekday);
    final end = settings.endDate ?? monday.addDays(12 * 7);
    final weeks = math.max(1, (monday.daysUntil(end) + 7) ~/ 7);
    final plans = [
      for (var w = 0; w < weeks; w++)
        dayPlansForWeek(monday.addDays(w * 7), settings),
    ];
    final current = (monday.daysUntil(today) / 7).floor().clamp(0, weeks - 1);
    final week = (_picked ?? current).clamp(0, weeks - 1);
    final days = [
      for (final w in plans)
        for (final d in w)
          if (!d.date.isAfter(end)) d,
    ];
    final step = (_length - 26) / math.max(1, days.length - 1);
    final longest = days.fold(
      1,
      (m, d) => math.max(m, d.runWalk?.interval.runSeconds ?? 0),
    );
    final minutes = plans[week].fold(
      0,
      (sum, d) =>
          sum +
          (d.runWalk == null
              ? 0
              : d.runWalk!.interval.repeats *
                    d.runWalk!.interval.runSeconds ~/
                    60),
    );
    final run = plans[week]
        .map((d) => d.runWalk)
        .nonNulls
        .fold<(int, String)?>(
          null,
          (best, r) => best == null || r.interval.runSeconds > best.$1
              ? (r.interval.runSeconds, l10n.runShortName(r))
              : best,
        );
    final left = today.daysUntil(end) ~/ 7;
    final distance = settings.goalDistance;

    return RunPage(
      title: l10n.wayTitle,
      onBack: widget.onBack,
      children: [
        Text(
          week == current
              ? l10n.calThisWeek
              : week < current
              ? l10n.togetherWeeksAgo(current - week)
              : l10n.wayInWeeks(week - current),
          style: EisnType.plain(EisnType.body, color: ink.accent),
        ),
        const SizedBox(height: Space.xxs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: week == current && !today.isAfter(end)
                  ? NightValue(
                      '$left',
                      l10n.wayToGo(left),
                      size: EisnType.hero,
                      unitSize: 18,
                    )
                  : NightValue(
                      '$minutes',
                      l10n.wayRunning,
                      size: EisnType.hero,
                      unitSize: 18,
                    ),
            ),
            if (run != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Text(
                  run.$2,
                  textAlign: TextAlign.end,
                  style: EisnType.plain(EisnType.body),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        DragAcross(
          label: l10n.wayTitle,
          value: l10n.wayWeek(week + 1, weeks),
          steps: weeks,
          position: (week + 0.5) / weeks,
          onMoved: (x) => setState(
            () => _picked = (x * weeks).floor().clamp(0, weeks - 1),
          ),
          child: DotPicture(
            size: const Size(348, 520),
            dots: [
              for (final (i, d) in days.indexed)
                if (_at(i * step) case final p)
                  if (d.runWalk case final r)
                    Dot(
                      p.dx,
                      p.dy,
                      d.date == today
                          ? 9
                          : (r == null
                                    ? 1.5
                                    : 2.2 +
                                          2.6 *
                                              math.sqrt(
                                                r.interval.runSeconds /
                                                    longest,
                                              )) +
                                (i ~/ 7 == week ? 1.2 : 0),
                      d.date == today
                          ? ink.accent
                          : i ~/ 7 == week
                          ? EisnNight.text
                          : d.date.isBefore(today)
                          ? done.containsKey(d.date)
                                ? ink.calm
                                : ink.calmLow
                          : r == null
                          ? EisnNight.dust
                          : EisnNight.missed,
                    ),
              if (_at(_length) case final p) Dot(p.dx, p.dy, 20, ink.accent),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.wayWeek(week + 1, weeks),
              style: EisnType.plain(EisnType.small, color: EisnNight.quiet),
            ),
            if (distance != null)
              Text(
                l10n.homeGoal(
                  l10n.raceName(distance),
                  DateFormat.MMMM()
                      .format(end.toLocalDateTime())
                      .toLowerCase(),
                ),
                style: EisnType.plain(EisnType.small, color: EisnNight.quiet),
              ),
          ],
        ),
      ],
    );
  }
}
