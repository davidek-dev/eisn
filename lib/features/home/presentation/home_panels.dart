import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/dots.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/plan_date.dart';
import '../../run/data/run_repository.dart';
import '../../run/domain/run_format.dart';
import 'home_history.dart';

/// Height of the swiped pictures on the home screen.
const double homePanelHeight = 404;

/// The training of the day as a big ring with its minutes.
class RingPanel extends StatelessWidget {
  const RingPanel({
    super.key,
    required this.dots,
    required this.minutes,
    required this.title,
    required this.label,
    this.onTap,
  });

  final List<Dot> dots;

  /// Null on a day with nothing planned.
  final int? minutes;
  final String title;

  /// The whole training in words, for screen readers.
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: nightGutter),
          child: Column(
            children: [
              Expanded(
                child: DotPicture(
                  size: const Size.square(340),
                  dots: dots,
                  child: minutes == null
                      ? null
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$minutes',
                              textScaler: TextScaler.noScaling,
                              style: EisnType.dots(84),
                            ),
                            Text(
                              l10n.homeMinutes,
                              textScaler: TextScaler.noScaling,
                              style: EisnType.plain(19),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),
              FittedBox(
                child: Text(title, style: EisnType.thin(EisnType.title)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every run: the line is the pace, the columns the distance, single grey
/// dots are the runs to come. Drag or tap to look at one.
class RunsPanel extends StatefulWidget {
  const RunsPanel({
    super.key,
    required this.runs,
    required this.nextMinutes,
    required this.goal,
  });

  /// Newest first, as the repository returns them.
  final List<RunSummary> runs;
  final List<int> nextMinutes;

  /// The goal and its month, such as "5 km in march". Null without one.
  final String? goal;

  @override
  State<RunsPanel> createState() => _RunsPanelState();
}

class _RunsPanelState extends State<RunsPanel> {
  static const _shown = 16;
  static const _slots = 24;

  int? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final runs = widget.runs.take(_shown).toList().reversed.toList();
    final at = runs.isEmpty
        ? -1
        : (_picked ?? runs.length - 1).clamp(0, runs.length - 1);
    final run = at < 0 ? null : runs[at];

    double px(int i) => 7 + i * 14.5;
    final km = [for (final r in runs) r.distanceMeters / 1000];
    // The plan knows minutes; the last run says how far those carry.
    final last = runs.lastOrNull;
    final perMinute = last == null || last.movingTime.inSeconds < 60
        ? 0.1
        : last.distanceMeters / 1000 / (last.movingTime.inSeconds / 60);
    final ahead = [
      for (final m in widget.nextMinutes.take(_slots - runs.length))
        m * perMinute,
    ];
    final most = [...km, ...ahead, 1.0].reduce(math.max);
    final land = <Dot>[];
    for (final (i, v) in [...km, ...ahead].indexed) {
      final top = math.max(0, (v / most * 11).round());
      final coming = i >= km.length;
      final sel = i == at;
      for (var r = coming ? top : 0; r <= top; r++) {
        land.add(
          Dot(
            px(i),
            246 - r * 14.4,
            r == top
                ? sel
                      ? 6.5
                      : coming
                      ? 3
                      : 4.6
                : 2.6,
            r == top
                ? sel
                      ? ink.accent
                      : coming
                      ? EisnNight.outline
                      : EisnNight.text
                : sel
                ? ink.accent
                : ink.accentLow,
          ),
        );
      }
    }
    final paces = [for (final r in runs) r.paceSecPerKm];
    final known = paces.nonNulls.toList();
    final fast = known.isEmpty ? 0.0 : known.reduce(math.min);
    final slow = known.isEmpty ? 1.0 : known.reduce(math.max);
    double py(double p) =>
        slow - fast < 1 ? 36 : 64 - (slow - p) / (slow - fast) * 54;
    final line = [
      for (final (i, p) in paces.indexed)
        if (p != null) Offset(px(i), py(p)),
    ];
    if (at >= 0 && paces[at] != null) {
      land.add(Dot(px(at), py(paces[at]!), 6.5, ink.accent));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: nightGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            run == null
                ? l10n.homeNoRuns
                : DateFormat('EEE d. MMM')
                      .format(run.startedAt.toLocal())
                      .toLowerCase(),
            style: EisnType.plain(EisnType.small, color: ink.accent),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: NightValue(
                  run == null
                      ? '0.0'
                      : (run.distanceMeters / 1000).toStringAsFixed(1),
                  l10n.runLiveUnitKm,
                  size: EisnType.panel,
                  unitSize: EisnType.lead,
                ),
              ),
              if (run?.paceSecPerKm case final pace?)
                Flexible(
                  child: FittedBox(
                    child: Text.rich(
                      TextSpan(
                        text: formatRunPace(pace),
                        style: EisnType.thin(36),
                        children: [
                          TextSpan(
                            text: '  ${l10n.runPerKm}',
                            style: EisnType.plain(18, color: EisnNight.quiet),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: DragAcross(
              label: l10n.homeRunsPicture,
              value: run == null
                  ? l10n.homeNoRuns
                  : l10n.runHistoryRow(
                      formatRunDistanceKm(run.distanceMeters),
                      formatRunClock(run.movingTime),
                      formatRunPace(run.paceSecPerKm),
                    ),
              steps: _slots,
              position: at < 0 ? 0 : at / _slots,
              onMoved: (x) {
                if (runs.isEmpty) return;
                setState(
                  () => _picked = (x * _slots).floor().clamp(
                    0,
                    runs.length - 1,
                  ),
                );
              },
              child: DotPicture(
                size: const Size(348, 256),
                dots: land,
                before: line.length < 2
                    ? null
                    : (canvas) => canvas.drawPath(
                        softLine(line),
                        Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 2.2
                          ..strokeCap = StrokeCap.round
                          ..color = ink.calm,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.homeRunCount(widget.runs.length),
                style: EisnType.plain(EisnType.small, color: EisnNight.quiet),
              ),
              if (widget.goal case final goal?)
                Text(
                  goal,
                  style: EisnType.plain(
                    EisnType.small,
                    color: EisnNight.quiet,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Training on every day of the last twelve weeks.
class WeeksPanel extends StatelessWidget {
  const WeeksPanel({super.key, required this.days, required this.today});

  final Map<PlanDate, TrainedDay> days;
  final PlanDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final monday = today.addDays(1 - today.weekday - 7 * (homeWeeks - 1));
    return Padding(
      padding: const EdgeInsets.fromLTRB(nightGutter, 28, nightGutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NightValue(
            '${days.length}',
            l10n.homeTrainings,
            size: EisnType.panel,
            unitSize: EisnType.lead,
          ),
          const SizedBox(height: 20),
          Expanded(
            child: DotPicture(
              size: const Size(348, 252),
              label: l10n.homeWeeksPicture(days.length),
              dots: [
                for (var w = 0; w < homeWeeks; w++)
                  for (var d = 0; d < 7; d++)
                    if (monday.addDays(w * 7 + d) case final day)
                      Dot(
                        14 + w * 29,
                        14 + d * 37,
                        day == today
                            ? 10.5
                            : days.containsKey(day)
                            ? 8.5
                            : 2.2,
                        day == today
                            ? ink.accent
                            : switch (days[day]) {
                                TrainedDay.run => ink.secondary,
                                TrainedDay.other => ink.rest,
                                null => EisnNight.faint,
                              },
                      ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}
