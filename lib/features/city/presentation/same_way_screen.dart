import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../goals/data/goals_provider.dart';
import '../../run/data/run_repository.dart';
import '../../run/domain/run_format.dart';
import '../../run/domain/run_replay.dart';
import '../../run/presentation/run_detail_screen.dart';
import '../../settings/data/settings_repository.dart';
import '../data/map_around.dart';
import 'map_drawing.dart';
import 'map_drawing_provider.dart';

/// Every run on the same way: drag to run it again against the first one.
/// Holds location data: never log it.
class SameWayScreen extends ConsumerStatefulWidget {
  const SameWayScreen({super.key, required this.id, required this.onClose});

  /// The run this page was opened from.
  final int id;
  final VoidCallback onClose;

  @override
  ConsumerState<SameWayScreen> createState() => _SameWayScreenState();
}

class _SameWayScreenState extends ConsumerState<SameWayScreen> {
  /// The chosen run, at first the one the page was opened from.
  late int _run = widget.id;

  /// How much of the run is over, 0 to 1.
  double _at = 0.7;

  /// More columns than this would be too narrow to tap.
  static const _most = 9;

  Future<void> _allowMap() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showEisnDialog(
      context: context,
      title: l10n.sameWayMap,
      body: l10n.sameWayAskMap,
      confirmLabel: l10n.shareLoadMap,
      cancelLabel: l10n.commonClose,
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(settingsRepositoryProvider).saveMapOnline(on: true);
    } on Object {
      return;
    }
    ref.invalidate(mapOnlineProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final all = ref.watch(sameWayRunsProvider(widget.id)).value;
    if (all == null || all.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(nightGutter),
            child: Column(
              children: [
                NightHead(
                  title: l10n.sameWayTitle,
                  actions: [
                    EisnIconButton(
                      icon: EisnGlyphs.close,
                      label: l10n.commonClose,
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
                const Spacer(),
                if (all == null)
                  const EisnDotLoader()
                else
                  Text(
                    l10n.shareNoRoute,
                    style: EisnType.plain(EisnType.body),
                  ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }
    final shades = Shades.of(context);
    final first = all.first;
    // The first run always stays, it is what the others are held against.
    final shown = all.length <= _most
        ? all
        : [first, ...all.sublist(all.length - _most + 1)];
    final run = all.firstWhere((r) => r.id == _run, orElse: () => all.last);
    final best = all.reduce(
      (a, b) => (b.paceSecPerKm ?? 1e9) < (a.paceSecPerKm ?? 1e9) ? b : a,
    );
    final mine = _replay(run), theirs = _replay(first);
    final time = run.movingTime * _at;
    final now = mine?.at(time), then = theirs?.at(time);
    final gap = now == null || then == null
        ? 0
        : (now.meters - then.meters).round();
    final paces = [for (final r in all) ?r.paceSecPerKm];
    final average = paces.isEmpty
        ? null
        : paces.reduce((a, b) => a + b) / paces.length;
    final day = DateFormat('EEE d. MMM')
        .format(run.startedAt.toLocal())
        .toLowerCase();
    final online = ref.watch(mapOnlineProvider).value;
    final map = ref.watch(mapDrawingProvider(widget.id)).value;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + Space.l,
        ),
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 390 / 470,
                child: Semantics(
                  image: true,
                  label: l10n.runRoutePicture,
                  child: ClipRect(
                    child: CustomPaint(
                      painter: mine == null
                          ? null
                          : _ReplayPainter(
                              replay: mine,
                              now: now!,
                              then: run.id == first.id ? null : then?.spot,
                              map: map,
                              shades: shades,
                            ),
                    ),
                  ),
                ),
              ),
              // The map runs out into the page.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 110,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          shades.ground.withValues(alpha: 0),
                          shades.ground,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: nightGutter,
                top: MediaQuery.paddingOf(context).top + Space.s,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: EisnNight.raised,
                    shape: BoxShape.circle,
                  ),
                  child: EisnIconButton(
                    icon: EisnGlyphs.chevronLeft,
                    label: l10n.commonBack,
                    onPressed: widget.onClose,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: nightGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.sameWayTitle,
                          style: EisnType.thin(EisnType.title),
                        ),
                      ),
                    ),
                    Text(
                      '${formatRunDistanceKm(run.distanceMeters)} '
                      '${l10n.runLiveUnitKm}',
                      style: EisnType.plain(EisnType.body),
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        run.id == first.id
                            ? l10n.sameWayFirst(day)
                            : l10n.sameWayAgainst(day),
                        style: EisnType.plain(EisnType.body),
                      ),
                    ),
                    if (run.id != first.id)
                      NightValue(
                        gap > 0 ? '+$gap' : '$gap',
                        l10n.sameWayMeters,
                        size: EisnType.value,
                        unitSize: EisnType.small,
                      ),
                  ],
                ),
                DragAcross(
                  label: l10n.sameWayReplay,
                  value: formatRunClock(time),
                  steps: 20,
                  position: _at,
                  onMoved: (x) => setState(() => _at = x),
                  child: SizedBox(
                    height: Sizes.tapTarget,
                    child: CustomPaint(
                      painter: _BarPainter(_at, shades.accent),
                    ),
                  ),
                ),
                const SizedBox(height: Space.s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: NightStat('${all.length}', l10n.sameWayRuns)),
                    Expanded(
                      child: NightStat(
                        formatRunPace(average),
                        l10n.sameWayAverage,
                      ),
                    ),
                    Expanded(
                      child: NightStat(
                        formatRunPace(run.paceSecPerKm),
                        run.id == best.id && all.length > 1
                            ? l10n.sameWayBest
                            : l10n.sameWayThis,
                        color: shades.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.l),
                _Paces(
                  runs: shown,
                  chosen: run.id,
                  onPicked: (id) {
                    HapticFeedback.selectionClick();
                    setState(() => _run = id);
                  },
                ),
                const SizedBox(height: Space.m),
                if (map != null)
                  Text(
                    l10n.shareMapSource,
                    style: EisnType.plain(11, color: EisnNight.quiet),
                  )
                else if (online == false)
                  NightLink(text: l10n.sameWayMap, onTap: _allowMap),
              ],
            ),
          ),
        ],
      ),
    );
  }

  final Map<int, RunReplay> _replays = {};

  RunReplay? _replay(RunSummary run) {
    final route = ref.watch(runDetailProvider(run.id)).value?.route;
    if (route == null || route.length < 2) return null;
    return _replays[run.id] ??= RunReplay(
      route,
      moving: run.movingTime,
      meters: run.distanceMeters,
    );
  }
}

/// The pace of every run, higher is faster.
class _Paces extends StatelessWidget {
  const _Paces({
    required this.runs,
    required this.chosen,
    required this.onPicked,
  });

  final List<RunSummary> runs;
  final int chosen;
  final ValueChanged<int> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shades = Shades.of(context);
    final paces = [for (final r in runs) r.paceSecPerKm ?? 1500.0];
    final fast = paces.reduce(math.min);
    final slow = math.max(paces.reduce(math.max), fast + 60);
    return SizedBox(
      height: 140,
      child: Row(
        children: [
          for (final (i, r) in runs.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: r.id == chosen,
                label:
                    '${DateFormat.MMMMEEEEd().format(r.startedAt.toLocal())}, '
                    '${l10n.runLivePaceSpoken(formatRunPace(r.paceSecPerKm))}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPicked(r.id),
                  child: DotPicture(
                    size: const Size(38, 140),
                    dots: [
                      if (((slow - paces[i]) / (slow - fast) * 10).round() + 1
                          case final top)
                        for (var k = 0; k <= top; k++)
                          Dot(
                            19,
                            133 - k * 11,
                            k == top
                                ? (r.id == chosen ? 5 : 4)
                                : (r.id == chosen ? 3.6 : 2.4),
                            k == top
                                ? EisnNight.text
                                : r.id == chosen
                                ? shades.accent
                                : shades.accentLow,
                          ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.at, this.color);

  final double at;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2, x = 11 + at * (size.width - 22);
    RRect bar(double to) => RRect.fromLTRBR(
      0,
      y - 2,
      to,
      y + 2,
      const Radius.circular(2),
    );
    canvas
      ..drawRRect(bar(size.width), Paint()..color = const Color(0xFF2A2A2E))
      ..drawRRect(bar(x), Paint()..color = color)
      ..drawCircle(Offset(x, y), 11, Paint()..color = EisnNight.text);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.at != at || old.color != color;
}

/// The way on the map, with the runner now and at the first time.
class _ReplayPainter extends CustomPainter {
  const _ReplayPainter({
    required this.replay,
    required this.now,
    required this.then,
    required this.map,
    required this.shades,
  });

  final RunReplay replay;
  final ({double meters, RunSpot? spot, int index}) now;

  /// Where the first run was at the same time, null when it is this one.
  final RunSpot? then;
  final MapDrawing? map;
  final Shades shades;

  @override
  void paint(Canvas canvas, Size size) {
    final route = replay.route;
    var south = 90.0, north = -90.0, west = 180.0, east = -180.0;
    for (final p in route) {
      south = math.min(south, p.latitude);
      north = math.max(north, p.latitude);
      west = math.min(west, p.longitude);
      east = math.max(east, p.longitude);
    }
    final squeeze = math.cos((south + north) / 2 * math.pi / 180);
    // Room for the back button above and the fade below.
    final box = Rect.fromLTRB(40, 90, size.width - 40, size.height - 100);
    final scale = math.min(
      box.width / math.max((east - west) * squeeze, 1e-6),
      box.height / math.max(north - south, 1e-6),
    );
    Offset at(RunSpot p) => Offset(
      box.center.dx + (p.lon - (west + east) / 2) * squeeze * scale,
      box.center.dy - (p.lat - (south + north) / 2) * scale,
    );

    if (map case final map?) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF0E0E10),
      );
      map.paint(
        canvas,
        at(map.ground.centre),
        scale / RoutePainter.metersPerDegree,
      );
    }
    final whole = Path(), done = Path();
    for (final (i, p) in route.indexed) {
      final o = at((lat: p.latitude, lon: p.longitude));
      if (i == 0) {
        whole.moveTo(o.dx, o.dy);
        done.moveTo(o.dx, o.dy);
      } else {
        whole.lineTo(o.dx, o.dy);
        if (i <= now.index) done.lineTo(o.dx, o.dy);
      }
    }
    final here = now.spot == null ? null : at(now.spot!);
    if (here != null) done.lineTo(here.dx, here.dy);
    Paint line(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color
      ..strokeWidth = width;
    canvas
      ..drawPath(whole, line(shades.ground, 16))
      ..drawPath(whole, line(shades.accentMid, 4.5))
      ..drawPath(done, line(shades.accent, 7));
    if (then case final then?) {
      canvas.drawCircle(at(then), 9, Paint()..color = EisnNight.quiet);
    }
    if (here != null) {
      canvas.drawCircle(here, 11, Paint()..color = EisnNight.text);
    }
  }

  @override
  bool shouldRepaint(_ReplayPainter old) =>
      old.now != now ||
      old.replay != replay ||
      old.map != map ||
      old.then != then ||
      old.shades.accent != shades.accent;
}
