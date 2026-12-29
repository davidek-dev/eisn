import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../health/data/health_history_repository.dart';
import '../../health/domain/health_history.dart';
import '../../home/presentation/home_screen.dart';
import '../../plan/domain/plan_date.dart';
import '../../run/data/run_providers.dart';
import '../../run/data/run_repository.dart';
import '../../run/domain/run_format.dart';

/// Weight, distance, sleep, pace and feeling of the last twelve weeks below
/// each other. Drag to read one week in all of them.
class TogetherScreen extends ConsumerStatefulWidget {
  const TogetherScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<TogetherScreen> createState() => _TogetherScreenState();
}

class _TogetherScreenState extends ConsumerState<TogetherScreen> {
  static const _weeks = 12;
  int _at = _weeks - 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final health =
        ref.watch(healthHistoryStoreProvider).value ?? HealthHistory.empty;
    final runs = ref.watch(runHistoryProvider).value ?? const <RunSummary>[];
    final feels = ref.watch(runFeelsProvider).value ?? const <int, int>{};
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final first = today.addDays(1 - today.weekday - 7 * (_weeks - 1));
    int week(PlanDate day) {
      final days = first.daysUntil(day);
      return days < 0 ? -1 : days ~/ 7;
    }

    List<double?> mean(Iterable<(int, double)> values) {
      final sum = List<double>.filled(_weeks, 0);
      final count = List<int>.filled(_weeks, 0);
      for (final (w, v) in values) {
        if (w < 0 || w >= _weeks) continue;
        sum[w] += v;
        count[w]++;
      }
      return [
        for (var i = 0; i < _weeks; i++)
          count[i] == 0 ? null : sum[i] / count[i],
      ];
    }

    int weekOf(RunSummary r) => week(PlanDate.fromLocal(r.startedAt));
    final km = List<double?>.filled(_weeks, 0);
    for (final r in runs) {
      final w = weekOf(r);
      if (w >= 0 && w < _weeks) km[w] = km[w]! + r.distanceMeters / 1000;
    }
    final tracks = <_Track>[
      _Track(
        l10n.togetherWeight,
        mean([for (final v in health.weight) (week(v.day), v.value)]),
        (v) => v.toStringAsFixed(1),
        EisnNight.text,
      ),
      _Track(
        l10n.runLiveUnitKm,
        km,
        (v) => v.toStringAsFixed(1),
        ink.calm,
        bars: true,
      ),
      _Track(
        l10n.homeSleep,
        mean([for (final v in health.sleep) (week(v.day), v.value)]),
        l10n.hoursText,
        ink.rest,
      ),
      _Track(
        l10n.runLivePace,
        mean([
          for (final r in runs)
            if (r.paceSecPerKm case final p?) (weekOf(r), p),
        ]),
        formatRunPace,
        ink.accentMid,
        upsideDown: true,
      ),
      _Track(
        l10n.togetherFeel,
        mean([
          for (final r in runs)
            if (feels[r.id] case final f?) (weekOf(r), f.toDouble()),
        ]),
        (v) => '${v.round()}',
        ink.calm,
      ),
    ];
    final ago = _weeks - 1 - _at;
    final when = ago == 0 ? l10n.calThisWeek : l10n.togetherWeeksAgo(ago);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        nightGutter,
        Space.m,
        nightGutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NightHead(
            title: l10n.togetherTitle,
            actions: [
              EisnIconButton(
                icon: EisnGlyphs.close,
                label: l10n.commonBack,
                color: EisnNight.quiet,
                onPressed: widget.onBack,
              ),
            ],
          ),
          Text(when, style: EisnType.plain(EisnType.small, color: ink.accent)),
          const SizedBox(height: Space.s),
          Expanded(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: DragAcross(
                label: l10n.togetherTitle,
                value: [
                  when,
                  for (final t in tracks)
                    '${t.name} ${t.values[_at] == null ? '-' : t.format(t.values[_at]!)}',
                ].join(', '),
                steps: _weeks,
                position: (_at + 0.5) / _weeks,
                onMoved: (x) => setState(
                  () => _at = (x * _weeks).floor().clamp(0, _weeks - 1),
                ),
                child: CustomPaint(
                  painter: _TrackPainter(at: _at, count: _weeks),
                  child: Column(
                    children: [
                      for (final t in tracks)
                        Expanded(
                          child: _TrackView(track: t, at: _at, ink: ink),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom + Space.s),
        ],
      ),
    );
  }
}

class _Track {
  const _Track(
    this.name,
    this.values,
    this.format,
    this.color, {
    this.bars = false,
    this.upsideDown = false,
  });

  final String name;
  final List<double?> values;
  final String Function(double value) format;
  final Color color;
  final bool bars;

  /// Smaller is better and drawn higher, for the pace.
  final bool upsideDown;
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter({required this.at, required this.count});

  final int at;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width / count;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(at * width, 0, width, size.height),
        const Radius.circular(14),
      ),
      Paint()..color = EisnColors.darkSurface,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) => old.at != at;
}

class _TrackView extends StatelessWidget {
  const _TrackView({required this.track, required this.at, required this.ink});

  final _Track track;
  final int at;
  final Shades ink;

  @override
  Widget build(BuildContext context) {
    final value = track.values[at];
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(track.name, style: EisnType.plain(EisnType.small)),
            ),
            Text(
              value == null ? '-' : track.format(value),
              style: EisnType.dots(EisnType.row),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SizedBox.expand(
              child: CustomPaint(painter: _LinePainter(track, at, ink)),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.track, this.at, this.ink);

  final _Track track;
  final int at;
  final Shades ink;

  @override
  void paint(Canvas canvas, Size size) {
    final known = track.values.nonNulls.toList();
    if (known.isEmpty) return;
    final low = track.bars ? 0.0 : known.reduce(math.min);
    final high = math.max(known.reduce(math.max), low + 0.001);
    final step = size.width / track.values.length;
    Offset? point(int i) {
      final v = track.values[i];
      if (v == null) return null;
      var part = high - low < 0.01 ? 0.5 : (v - low) / (high - low);
      if (track.upsideDown) part = 1 - part;
      return Offset(
        (i + 0.5) * step,
        size.height - 5 - part * (size.height - 10),
      );
    }

    final points = [for (var i = 0; i < track.values.length; i++) ?point(i)];
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = track.bars ? 6 : 2
      ..color = track.color;
    if (track.bars) {
      for (final p in points) {
        canvas.drawLine(Offset(p.dx, size.height - 5), p, paint);
      }
    } else {
      canvas.drawPath(softLine(points), paint);
    }
    if (point(at) case final p?) {
      canvas.drawCircle(p, 5, Paint()..color = ink.accent);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.at != at || old.track != track;
}
