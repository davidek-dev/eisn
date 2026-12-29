import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/plan_date.dart';
import '../data/run_providers.dart';
import '../data/run_repository.dart';
import '../domain/run_format.dart';
import 'run_routes.dart';

/// The run section: the year as a ring with one ray per week, the last runs
/// and the ways into every other picture of them.
class RunTab extends ConsumerStatefulWidget {
  const RunTab({
    super.key,
    required this.onAllRuns,
    required this.onBestHour,
    required this.onWay,
  });

  final VoidCallback onAllRuns;
  final VoidCallback onBestHour;
  final VoidCallback onWay;

  @override
  ConsumerState<RunTab> createState() => _RunTabState();
}

class _RunTabState extends ConsumerState<RunTab> {
  /// The week under the finger, null for the whole year.
  int? _week;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final history = ref.watch(runHistoryProvider);
    final runs = history.value ?? const <RunSummary>[];
    final now = ref.watch(nowProvider.select(startOfDay));
    final start = PlanDate(now.year, 1, 1);
    final km = List<double>.filled(53, 0);
    for (final r in runs) {
      final day = PlanDate.fromLocal(r.startedAt);
      if (day.year != now.year) continue;
      km[start.daysUntil(day) ~/ 7] += r.distanceMeters / 1000;
    }
    final most = math.max(5, km.reduce(math.max));
    final current = start.daysUntil(PlanDate.fromLocal(now)) ~/ 7;
    final week = _week;
    final total = km.fold(0.0, (a, b) => a + b);
    final value = week == null
        ? (total < 10 ? total.toStringAsFixed(1) : '${total.round()}')
        : km[week].toStringAsFixed(1);
    final unit = week == null
        ? l10n.runKmInYear('${now.year}')
        : l10n.runKmInWeek(
            DateFormat.MMMd()
                .format(start.addDays(week * 7).toLocalDateTime())
                .toLowerCase(),
          );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        nightGutter,
        Space.m,
        nightGutter,
        MediaQuery.paddingOf(context).bottom + Space.l,
      ),
      children: [
        NightHead(title: l10n.sectionRun),
        const SizedBox(height: Space.m),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, box) => Semantics(
                  label: l10n.runYearPicture,
                  value: '$value $unit',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTapDown: (d) => _touch(d.localPosition, box.maxWidth),
                    onPanUpdate: (d) => _touch(d.localPosition, box.maxWidth),
                    child: DotPicture(
                      size: const Size.square(330),
                      dots: [
                        for (var i = 0; i < 53; i++)
                          if (i / 53 * math.pi * 2 - math.pi / 2
                              case final a)
                            if (km[i] == 0
                                    ? 0
                                    : math.max(1, (km[i] / most * 9).round())
                                case final n)
                              for (var k = 0; k <= n; k++)
                                Dot(
                                  165 + math.cos(a) * (82 + k * 8.6),
                                  165 + math.sin(a) * (82 + k * 8.6),
                                  k == 0 ? 1.8 : 2.1 + k * 0.2,
                                  i == week
                                      ? EisnNight.text
                                      : k == 0
                                      ? EisnNight.faint
                                      : i == current || k == n
                                      ? ink.accent
                                      : ink.accentMid,
                                ),
                      ],
                      child: SizedBox(
                        width: 150,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              child: Text(
                                value,
                                textScaler: TextScaler.noScaling,
                                style: EisnType.dots(58),
                              ),
                            ),
                            const SizedBox(height: Space.xs),
                            FittedBox(
                              child: Text(
                                unit,
                                textScaler: TextScaler.noScaling,
                                style: EisnType.plain(EisnType.body),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        NightButton(
          label: l10n.runLiveOpen,
          icon: EisnGlyphs.play,
          color: ink.accent,
          ink: ink.ground,
          height: 56,
          onPressed: () => context.push(runPath),
        ),
        const SizedBox(height: Space.m),
        if (history.hasError)
          Text(l10n.runHistoryError, style: EisnType.plain(EisnType.body))
        else if (runs.isEmpty && !history.isLoading)
          Text(l10n.runHistoryEmpty, style: EisnType.plain(EisnType.body))
        else
          for (final (i, run) in runs.take(5).indexed)
            RunRow(run: run, latest: i == 0),
        const SizedBox(height: Space.s),
        NightLink(text: l10n.ringsTitle, onTap: widget.onAllRuns),
        NightLink(text: l10n.hourTitle, onTap: widget.onBestHour),
        NightLink(text: l10n.wayTitle, onTap: widget.onWay),
      ],
    );
  }

  void _touch(Offset p, double width) {
    final d = p - Offset(width / 2, width / 2);
    if (d.distance < width * 0.2) {
      setState(() => _week = null);
      return;
    }
    final turn = (math.atan2(d.dy, d.dx) + math.pi / 2) / (math.pi * 2);
    setState(() => _week = ((turn % 1) * 53).round() % 53);
  }
}

/// One run as a row of dots, one per quarter of a kilometre.
class RunRow extends StatelessWidget {
  const RunRow({super.key, required this.run, this.latest = false});

  final RunSummary run;
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final km = run.distanceMeters / 1000;
    // Long runs get fewer, not smaller, dots.
    final unit = km > 4 ? km / 16 : 0.25;
    final count = math.max(1, (km / unit).round());
    final date = DateFormat('EEE d').format(run.startedAt.toLocal());
    return Semantics(
      button: true,
      label:
          '${DateFormat.MMMMEEEEd().format(run.startedAt.toLocal())}, '
          '${l10n.runHistoryRow(formatRunDistanceKm(run.distanceMeters), formatRunClock(run.movingTime), formatRunPace(run.paceSecPerKm))}',
      excludeSemantics: true,
      onTap: () => context.push(runDetailPath(run.id)),
      child: InkWell(
        onTap: () => context.push(runDetailPath(run.id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Row(
            children: [
              SizedBox(
                width: 74,
                child: Text(
                  date.toLowerCase(),
                  style: EisnType.plain(
                    EisnType.small,
                    color: EisnNight.quiet,
                  ),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 20,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 190,
                      height: 20,
                      child: DotPicture(
                        size: const Size(190, 20),
                        dots: [
                          for (var i = 0; i < count; i++)
                            Dot(
                              5 + i * 11.8,
                              10,
                              i == count - 1 ? 4.6 : 2.6,
                              i < count - 1
                                  ? ink.accentLow
                                  : latest
                                  ? ink.accent
                                  : EisnNight.text,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                km.toStringAsFixed(1),
                style: EisnType.dots(EisnType.row),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every run as a ring around the one before, like the rings of a tree.
class RingsScreen extends ConsumerStatefulWidget {
  const RingsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<RingsScreen> createState() => _RingsScreenState();
}

class _RingsScreenState extends ConsumerState<RingsScreen> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final runs = (ref.watch(runHistoryProvider).value ?? const <RunSummary>[])
        .reversed
        .toList();
    final at = runs.isEmpty
        ? -1
        : (_picked ?? runs.length - 1).clamp(0, runs.length - 1);
    final run = at < 0 ? null : runs[at];
    double sum(int to) =>
        runs.take(to + 1).fold(0.0, (s, r) => s + r.distanceMeters) / 1000;
    final grown = run == null
        ? 0.0
        : (run.distanceMeters - runs.first.distanceMeters) / 1000;

    return RunPage(
      title: l10n.ringsTitle,
      onBack: widget.onBack,
      children: [
        if (run == null)
          Text(l10n.runHistoryEmpty, style: EisnType.plain(EisnType.body))
        else ...[
          DragAcross(
            label: l10n.ringsTitle,
            value: l10n.ringsNumber(at + 1),
            steps: runs.length,
            position: (at + 0.5) / runs.length,
            onMoved: (x) => setState(
              () => _picked = (x * runs.length).floor().clamp(
                0,
                runs.length - 1,
              ),
            ),
            child: AspectRatio(
              aspectRatio: 348 / 420,
              child: CustomPaint(
                painter: _RingsPainter(
                  km: [for (final r in runs) r.distanceMeters / 1000],
                  at: at,
                  ink: ink,
                ),
              ),
            ),
          ),
          Text(
            DateFormat('EEE d. MMM')
                .format(run.startedAt.toLocal())
                .toLowerCase(),
            style: EisnType.plain(EisnType.body, color: ink.accent),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: NightValue(
                  sum(at).toStringAsFixed(1),
                  l10n.runLiveUnitKm,
                  size: EisnType.hero,
                  unitSize: 18,
                ),
              ),
              Text(
                l10n.ringsNumber(at + 1),
                style: EisnType.thin(EisnType.title),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              Expanded(
                child: NightStat(
                  (run.distanceMeters / 1000).toStringAsFixed(1),
                  l10n.runLiveUnitKm,
                ),
              ),
              Expanded(
                child: NightStat(
                  formatRunPace(run.paceSecPerKm),
                  l10n.runPerKm,
                ),
              ),
              Expanded(
                child: NightStat(
                  '${grown < 0 ? '\u2212' : '+'}${grown.abs().toStringAsFixed(1)}',
                  l10n.ringsSince,
                  color: ink.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          NightLink(
            text: l10n.homeSeeRun,
            onTap: () => context.push(runDetailPath(run.id)),
          ),
        ],
      ],
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({required this.km, required this.at, required this.ink});

  final List<double> km;
  final int at;
  final Shades ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 348);
    final total = km.fold(0.0, (a, b) => a + math.max(b, 0.2));
    // The tree always fills the page; early on the rings are far apart.
    final grow = math.min(8.0, 160 / total);
    var radius = 14.0;
    for (final (i, k) in km.indexed) {
      final width = math.max(k, 0.2) * grow;
      radius += width;
      final path = Path();
      for (var j = 0; j <= 90; j++) {
        final a = j / 90 * math.pi * 2;
        final wave =
            math.sin(a * 2 + 0.6) * 0.035 +
            math.sin(a * 3 + i * 0.12) * 0.022 +
            math.sin(a * 5 + i * 0.3) * 0.009;
        final r = radius * (1 + wave);
        final x = 174 + math.cos(a) * r * 0.94;
        final y = 210 + math.sin(a) * r * 1.08;
        j == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path..close(),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == at
              ? 4
              : i < at
              ? math.max(0.6, math.min(1.2 + k * 0.5, width * 0.6))
              : 1
          ..color = i == at
              ? ink.accent
              : i > at
              ? EisnNight.selected
              : i.isOdd
              ? ink.accentMid
              : ink.accentLow,
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.at != at || old.km != km;
}

/// A page below the run section: title, close button and content.
class RunPage extends StatelessWidget {
  const RunPage({
    super.key,
    required this.title,
    required this.onBack,
    required this.children,
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.fromLTRB(
      nightGutter,
      Space.m,
      nightGutter,
      MediaQuery.paddingOf(context).bottom + Space.l,
    ),
    children: [
      NightHead(
        title: title,
        actions: [
          EisnIconButton(
            icon: EisnGlyphs.close,
            label: AppLocalizations.of(context).commonBack,
            color: EisnNight.quiet,
            onPressed: onBack,
          ),
        ],
      ),
      const SizedBox(height: Space.m),
      ...children,
    ],
  );
}
