import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../city/presentation/map_drawing.dart';
import '../../city/presentation/map_drawing_provider.dart';
import '../../goals/data/goals_provider.dart';
import '../data/run_repository.dart';
import '../domain/position_fix.dart';
import '../domain/run_format.dart';
import '../domain/run_interval_plan.dart';
import '../domain/run_profile.dart';
import 'run_routes.dart';

part 'run_detail_screen.g.dart';

/// A stored run with its route. Contains location data: never log it.
@riverpod
Future<({RunSummary run, List<PositionFix> route})?> runDetail(
  Ref ref,
  int id,
) async {
  final repository = ref.watch(runRepositoryProvider);
  final run = await repository.run(id);
  if (run == null) return null;
  return (run: run, route: await repository.route(id));
}

/// One run: the route, the result, and the pace minute by minute. Drag over
/// the pace to go through the run again.
///
/// Used after a run, where [onHowWasIt] leads on to the feeling, and from
/// the list of runs, where it is null.
class RunDetailScreen extends ConsumerWidget {
  const RunDetailScreen({
    super.key,
    required this.id,
    required this.onClose,
    this.onHowWasIt,
  });

  final int id;
  final VoidCallback onClose;
  final VoidCallback? onHowWasIt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(runDetailProvider(id));
    return Scaffold(
      body: switch (detail) {
        AsyncValue(:final value?) => _RunDetail(
          run: value.run,
          route: value.route,
          onClose: onClose,
          onHowWasIt: onHowWasIt,
        ),
        AsyncValue(isLoading: true) => const Center(child: EisnDotLoader()),
        _ => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(nightGutter),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: EisnIconButton(
                    icon: EisnGlyphs.close,
                    label: l10n.commonClose,
                    onPressed: onClose,
                  ),
                ),
                const SizedBox(height: Space.xl),
                Text(l10n.runHistoryError, style: EisnType.plain(EisnType.body)),
              ],
            ),
          ),
        ),
      },
    );
  }
}

class _RunDetail extends ConsumerStatefulWidget {
  const _RunDetail({
    required this.run,
    required this.route,
    required this.onClose,
    required this.onHowWasIt,
  });

  final RunSummary run;
  final List<PositionFix> route;
  final VoidCallback onClose;
  final VoidCallback? onHowWasIt;

  @override
  ConsumerState<_RunDetail> createState() => _RunDetailState();
}

class _RunDetailState extends ConsumerState<_RunDetail> {
  late final List<RunSlice> _slices = runSlices(
    widget.route,
    moving: widget.run.movingTime,
    meters: widget.run.distanceMeters,
    plan: widget.run.intervals.isEmpty ? null : widget.run.intervals,
  );

  /// The slice under the finger, null for the whole run.
  int? _at;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final run = widget.run;
    final at = _at;
    final slice = at == null ? null : _slices[at];
    final running = runningPace(_slices);
    final map = ref.watch(mapDrawingProvider(run.id)).value;
    final again = ref.watch(sameWayRunsProvider(run.id)).value?.length ?? 0;

    final (third, thirdLabel) = slice == null
        ? running == null
              ? (
                  DateFormat.Hm().format(run.startedAt.toLocal()),
                  l10n.runStartedAt,
                )
              : (formatRunPace(running), l10n.runWhenRunning)
        : (switch (slice.phase) {
            RunPhase.run => l10n.runLivePhaseRun,
            RunPhase.walk => l10n.runLivePhaseWalk,
            null => formatRunClock(slice.moving),
          }, l10n.runNow);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(nightGutter, Space.s, nightGutter, Space.l),
        children: [
          Row(
            children: [
              EisnIconButton(
                icon: EisnGlyphs.close,
                label: l10n.commonClose,
                onPressed: widget.onClose,
              ),
              Expanded(
                child: Text(
                  DateFormat('EEEE, d. MMMM')
                      .format(run.startedAt.toLocal())
                      .toLowerCase(),
                  textAlign: TextAlign.end,
                  style: EisnType.plain(
                    EisnType.small,
                    color: EisnNight.quiet,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          if (widget.route.length > 1)
            AspectRatio(
              aspectRatio: 348 / 330,
              child: Semantics(
                image: true,
                label: l10n.runRoutePicture,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: CustomPaint(
                    painter: RoutePainter(
                      route: widget.route,
                      slices: _slices,
                      here: slice?.position,
                      ink: ink,
                      map: map,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: Space.m),
          NightValue(
            formatRunDistanceKm(slice?.meters ?? run.distanceMeters),
            l10n.runLiveUnitKm,
            size: EisnType.result,
            unitSize: EisnType.lead,
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: NightStat(
                  formatRunClock(slice?.moving ?? run.movingTime),
                  l10n.runLiveDuration,
                ),
              ),
              Expanded(
                child: NightStat(
                  formatRunPace(
                    slice == null ? run.paceSecPerKm : slice.paceSecPerKm,
                  ),
                  l10n.runPerKm,
                ),
              ),
              Expanded(
                child: NightStat(third, thirdLabel, color: ink.accent),
              ),
            ],
          ),
          if (_slices.isNotEmpty) ...[
            const SizedBox(height: 24),
            DragAcross(
              label: l10n.runMinutePicture,
              value: slice == null
                  ? l10n.runWhole
                  : '${formatRunClock(slice.moving)}, '
                        '${l10n.runLivePaceSpoken(formatRunPace(slice.paceSecPerKm))}',
              steps: _slices.length,
              position: (at ?? _slices.length) / _slices.length,
              onMoved: (x) => setState(() {
                final i = (x * (_slices.length + 1)).floor();
                _at = i >= _slices.length ? null : i;
              }),
              child: DotPicture(
                size: const Size(348, 146),
                dots: _paceDots(ink),
              ),
            ),
          ],
          if (map != null) ...[
            const SizedBox(height: Space.s),
            Text(
              l10n.shareMapSource,
              style: EisnType.plain(11, color: EisnNight.quiet),
            ),
          ],
          const SizedBox(height: Space.m),
          if (again > 1)
            NightLink(
              text: l10n.sameWayLink(again),
              onTap: () => context.push(sameWayPath(run.id)),
            ),
          const SizedBox(height: Space.s),
          if (widget.onHowWasIt case final next?) ...[
            NightButton(label: l10n.runHowWasIt, height: 56, onPressed: next),
            const SizedBox(height: Space.s),
          ],
          if (widget.route.length > 1)
            NightButton(
              label: l10n.shareButton,
              height: 56,
              outlined: true,
              ink: EisnNight.text,
              onPressed: () => context.push(runSharePath(run.id)),
            ),
        ],
      ),
    );
  }

  /// One column per slice, higher is faster.
  List<Dot> _paceDots(Shades ink) {
    final paces = [for (final s in _slices) s.paceSecPerKm];
    final known = paces.nonNulls.where((p) => p < 1500).toList();
    if (known.isEmpty) return const [];
    final fast = known.reduce(math.min);
    final slow = math.max(known.reduce(math.max), fast + 60);
    final gap = 336 / (_slices.length - 1);
    return [
      for (final (i, slice) in _slices.indexed)
        if ((((slow - math.min(paces[i] ?? slow, slow)) / (slow - fast)) * 11)
                .round()
            case final top)
          for (var r = 0; r <= top; r++)
            Dot(
              6 + i * gap,
              140 - r * 11.6,
              r == top
                  ? i == _at
                        ? 5.5
                        : 3.6
                  : slice.phase == RunPhase.walk
                  ? 1.7
                  : 2.7,
              _at != null && i > _at!
                  ? r == top
                        ? EisnNight.missed
                        : EisnNight.dust
                  : r == top
                  ? EisnNight.text
                  : slice.phase == RunPhase.walk
                  ? ink.accentLow
                  : ink.accent,
            ),
    ];
  }
}

/// The route as a line, thick where it was run and thin where it was walked.
class RoutePainter extends CustomPainter {
  RoutePainter({
    required this.route,
    required this.ink,
    this.slices = const [],
    this.here,
    this.line,
    this.map,
  });

  final List<PositionFix> route;
  final List<RunSlice> slices;
  final PositionFix? here;
  final Shades ink;

  /// Draws the whole route in one colour, for small pictures.
  final Color? line;

  /// The map behind the route, null without one.
  final MapDrawing? map;

  @override
  void paint(Canvas canvas, Size size) {
    if (route.length < 2) return;
    final lat = route.map((p) => p.latitude);
    final lon = route.map((p) => p.longitude);
    final south = lat.reduce(math.min), north = lat.reduce(math.max);
    final west = lon.reduce(math.min), east = lon.reduce(math.max);
    // Degrees of longitude are shorter away from the equator.
    final squeeze = math.cos((south + north) / 2 * math.pi / 180);
    final width = math.max((east - west) * squeeze, 1e-6);
    final height = math.max(north - south, 1e-6);
    final edge = size.shortestSide * 0.1;
    final scale = math.min(
      (size.width - 2 * edge) / width,
      (size.height - 2 * edge) / height,
    );
    Offset place(double lat, double lon) => Offset(
      size.width / 2 + ((lon - (west + east) / 2) * squeeze) * scale,
      size.height / 2 - (lat - (south + north) / 2) * scale,
    );
    Offset at(PositionFix p) => place(p.latitude, p.longitude);
    if (map case final map?) {
      final centre = map.ground.centre;
      map.paint(canvas, place(centre.lat, centre.lon), scale / metersPerDegree);
    }

    final unit = size.shortestSide / 348;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path trace(Iterable<PositionFix> points) {
      final path = Path();
      PositionFix? last;
      for (final p in points) {
        final o = at(p);
        // A pause is a gap in the line.
        if (last == null || p.time.difference(last.time) > pauseGap) {
          path.moveTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
        last = p;
      }
      return path;
    }

    if (line case final line?) {
      canvas.drawPath(
        trace(route),
        paint
          ..color = line
          ..strokeWidth = math.max(1.6, size.shortestSide * 0.035),
      );
      return;
    }
    final phased = slices.any((s) => s.phase != null);
    canvas.drawPath(
      trace(route),
      paint
        ..color = phased ? ink.accentMid : ink.accent
        ..strokeWidth = (phased ? 4.5 : 7) * unit,
    );
    if (phased) {
      paint
        ..color = ink.accent
        ..strokeWidth = 8 * unit;
      DateTime? from = route.first.time;
      for (final (i, s) in slices.indexed) {
        final end = s.position?.time;
        if (end == null || from == null) continue;
        if (s.phase == RunPhase.run) {
          final start = i == 0 ? route.first.time : from;
          canvas.drawPath(
            trace(
              route.where(
                (p) => !p.time.isBefore(start) && !p.time.isAfter(end),
              ),
            ),
            paint,
          );
        }
        from = end;
      }
    }
    final mark = here ?? route.last;
    canvas
      ..drawCircle(at(mark), 13 * unit, Paint()..color = ink.ground)
      ..drawCircle(at(mark), 8.5 * unit, Paint()..color = EisnNight.text);
  }

  /// Metres in one degree of latitude.
  static const metersPerDegree = 111319.5;

  @override
  bool shouldRepaint(RoutePainter old) =>
      old.here != here ||
      old.map != map ||
      old.route != route || old.ink.accent != ink.accent;
}
