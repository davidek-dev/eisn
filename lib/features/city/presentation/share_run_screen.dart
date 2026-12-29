import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../run/domain/run_profile.dart';
import '../../run/presentation/run_detail_screen.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/theme_view_model.dart';
import '../data/city_providers.dart';
import '../data/city_studio.dart';
import '../domain/city_map.dart';
import '../domain/clay_card.dart';
import '../domain/clay_look.dart';
import '../domain/clay_picture.dart';
import '../domain/shown_route.dart';
import 'share_card.dart';
import 'share_facts.dart';

enum _Stage { asking, loading, failed, noRoute, ready }

/// Turns a run into a picture to share: the city as clay, the way as a cord.
/// Drag to turn it.
///
/// Holds location data: never log it. Start and finish are cut off before
/// anything is drawn, see [ShownRoute].
class ShareRunScreen extends ConsumerStatefulWidget {
  const ShareRunScreen({super.key, required this.id, required this.onClose});

  final int id;
  final VoidCallback onClose;

  @override
  ConsumerState<ShareRunScreen> createState() => _ShareRunScreenState();
}

class _ShareRunScreenState extends ConsumerState<ShareRunScreen>
    with SingleTickerProviderStateMixin {
  _Stage _stage = _Stage.loading;
  ShareFacts? _facts;
  ShownRoute? _route;
  CityStudio? _studio;

  ShareFrame _frame = ShareFrame.ring;
  ClayStyle _style = ClayStyle.clay;
  double _turn = 0;
  bool _sharing = false;

  ui.Image? _city;

  /// Only one picture is taken at a time; of all wishes that come
  /// meanwhile the last one counts.
  bool _busy = false;
  CityShot? _wish;
  Timer? _rest;

  /// The city growing out of the plate, once when it opens.
  late final Ticker _opening;
  static const _openingTime = Duration(milliseconds: 2600);

  @override
  void initState() {
    super.initState();
    _opening = createTicker(_grow);
    // Keeps the run loaded while the page is open.
    ref.listenManual(runDetailProvider(widget.id), (_, _) {});
    unawaited(_begin());
  }

  @override
  void dispose() {
    _opening.dispose();
    _rest?.cancel();
    _studio?.close();
    _city?.dispose();
    super.dispose();
  }

  Future<void> _begin() async {
    try {
      final detail = await ref.read(runDetailProvider(widget.id).future);
      if (!mounted) return;
      if (detail == null || detail.route.length < 2) {
        setState(() => _stage = _Stage.noRoute);
        return;
      }
      final (:run, :route) = detail;
      _facts = ShareFacts.of(
        run,
        runSlices(
          route,
          moving: run.movingTime,
          meters: run.distanceMeters,
          plan: run.intervals.isEmpty ? null : run.intervals,
        ),
      );
      final shown = ShownRoute.of([
        for (final p in route) (lat: p.latitude, lon: p.longitude),
      ]);
      if (shown.pieces.isEmpty) {
        setState(() => _stage = _Stage.noRoute);
        return;
      }
      _route = shown;
      final allowed = await ref.read(settingsRepositoryProvider).loadMapOnline();
      if (!mounted) return;
      if (allowed) {
        await _load();
      } else {
        setState(() => _stage = _Stage.asking);
      }
    } on Object {
      if (mounted) setState(() => _stage = _Stage.failed);
    }
  }

  Future<void> _allow() async {
    setState(() => _stage = _Stage.loading);
    try {
      await ref.read(settingsRepositoryProvider).saveMapOnline(on: true);
    } on Object {
      // Then it asks again next time.
    }
    if (mounted) await _load();
  }

  Future<void> _load() async {
    final route = _route;
    if (route == null) return _begin();
    setState(() => _stage = _Stage.loading);
    try {
      final source = ref.read(mapTilesProvider);
      final open = ref.read(openCityStudioProvider);
      final ids = tilesOf(route).toList();
      final tiles = <TileId, Uint8List>{};
      // A few at a time, the server is free for everyone.
      for (var i = 0; i < ids.length; i += 4) {
        final some = ids.sublist(i, math.min(i + 4, ids.length));
        final loaded = await Future.wait([for (final id in some) source.load(id)]);
        tiles.addAll(Map.fromIterables(some, loaded));
      }
      if (!mounted) return;
      final studio = await open(route, tiles);
      if (!mounted) {
        studio.close();
        return;
      }
      _studio = studio;
      setState(() => _stage = _Stage.ready);
      _open();
    } on Object {
      if (mounted) setState(() => _stage = _Stage.failed);
    }
  }

  ClayLook _look() {
    final palette = ref.read(themeViewModelProvider).value ?? Palettes.coral;
    int rgb(Color c) => c.toARGB32() & 0xffffff;
    final accent = palette.dark.accent;
    return ClayLook.of(
      _style,
      accent: rgb(accent),
      strong: rgb(Color.lerp(accent, palette.light.accent, 0.5)!),
      calm: rgb(Shades.of(context).calm),
    );
  }

  CityShot _shot(int width, {int fine = 1, double rise = 1, double drawn = 1}) =>
      CityShot(
        frame: _frame,
        look: _look(),
        km: _facts!.km,
        spokes: _facts!.spokes,
        width: width,
        fine: fine,
        turn: _turn,
        rise: rise,
        drawn: drawn,
      );

  void _open() {
    _opening.stop();
    if (MediaQuery.disableAnimationsOf(context)) {
      _take(_shot(_sharp));
      return;
    }
    unawaited(_opening.start());
  }

  void _grow(Duration elapsed) {
    final t = elapsed.inMicroseconds / _openingTime.inMicroseconds;
    if (t >= 1) {
      _opening.stop();
      _take(_shot(_sharp));
      return;
    }
    _take(
      _shot(
        _quick,
        rise: Curves.easeOutCubic.transform((t / 0.45).clamp(0.02, 1)),
        drawn: Curves.easeInOut.transform(((t - 0.35) / 0.65).clamp(0, 1)),
      ),
    );
  }

  /// Small pictures while something moves, a sharp one when it rests.
  static const _quick = 360, _sharp = 1080;

  void _drag(double dx) {
    _opening.stop();
    _turn += dx * 0.45;
    _take(_shot(_quick));
    _rest?.cancel();
    _rest = Timer(const Duration(milliseconds: 160), () => _take(_shot(_sharp)));
  }

  void _change(VoidCallback change) {
    HapticFeedback.selectionClick();
    _opening.stop();
    _rest?.cancel();
    setState(change);
    _take(_shot(_quick));
    _rest = Timer(const Duration(milliseconds: 40), () => _take(_shot(_sharp)));
  }

  void _take(CityShot shot) {
    if (_busy) {
      _wish = shot;
      return;
    }
    unawaited(_picture(shot));
  }

  Future<void> _picture(CityShot shot) async {
    final studio = _studio;
    if (studio == null) return;
    _busy = true;
    try {
      final image = await _decode(await studio.take(shot));
      if (!mounted) {
        image.dispose();
        return;
      }
      final before = _city;
      setState(() => _city = image);
      before?.dispose();
    } on Object {
      // The last good picture stays.
    }
    _busy = false;
    final wish = _wish;
    _wish = null;
    if (wish != null && mounted) _take(wish);
  }

  static Future<ui.Image> _decode(ClayImage image) {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      image.rgba,
      image.width,
      image.height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  ShareCardPainter _card(ui.Image? city) {
    final l10n = AppLocalizations.of(context);
    final look = _look();
    return ShareCardPainter(
      facts: _facts!,
      words: ShareWords(
        km: l10n.runLiveUnitKm,
        pace: '${_facts!.pace} ${l10n.runPerKm}',
        map: l10n.shareMapSource,
      ),
      frame: _frame,
      ink: Color(0xFF000000 | look.ink),
      ground: Color(0xFF000000 | look.ground),
      city: city,
      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
    );
  }

  Future<void> _share() async {
    final studio = _studio;
    if (studio == null || _sharing) return;
    _opening.stop();
    setState(() => _sharing = true);
    final failed = AppLocalizations.of(context).shareFailed;
    ui.Image? city;
    try {
      city = await _decode(await studio.take(_shot(1080, fine: 2)));
      if (!mounted) return;
      final png = await _card(city).toPng();
      if (!mounted) return;
      await ref.read(pictureShareProvider).share(png);
    } on Object {
      if (mounted) showEisnToast(context, message: failed);
    } finally {
      city?.dispose();
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Kept alive while the page is open: _look reads it.
    ref.watch(themeViewModelProvider);
    return Scaffold(
      backgroundColor: EisnNight.raised,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            nightGutter,
            Space.s,
            nightGutter,
            Space.m,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NightHead(
                title: l10n.shareTitle,
                actions: [
                  EisnIconButton(
                    icon: EisnGlyphs.close,
                    label: l10n.commonClose,
                    color: EisnNight.quiet,
                    onPressed: widget.onClose,
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              Expanded(
                child: switch (_stage) {
                  _Stage.asking => _Words(
                    l10n.shareAskMap,
                    button: l10n.shareLoadMap,
                    onPressed: _allow,
                  ),
                  _Stage.failed => _Words(
                    l10n.shareMapFailed,
                    button: l10n.shareAgain,
                    onPressed: _load,
                  ),
                  _Stage.noRoute => _Words(l10n.shareNoRoute),
                  _Stage.loading => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const EisnDotLoader(),
                      const SizedBox(height: Space.m),
                      Text(
                        l10n.shareLoading,
                        style: EisnType.plain(
                          EisnType.body,
                          color: EisnNight.quiet,
                        ),
                      ),
                    ],
                  ),
                  _Stage.ready => _picturePart(l10n),
                },
              ),
              if (_stage == _Stage.ready) ...[
                const SizedBox(height: Space.m),
                _controls(l10n),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _picturePart(AppLocalizations l10n) => Center(
    child: AspectRatio(
      aspectRatio: ShareLayout.width / ShareLayout.height,
      child: Semantics(
        image: true,
        label: l10n.sharePicture(_facts!.km),
        hint: l10n.shareTurnHint,
        child: GestureDetector(
          onHorizontalDragUpdate: (d) => _drag(d.delta.dx),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: CustomPaint(painter: _card(_city)),
          ),
        ),
      ),
    ),
  );

  Widget _controls(AppLocalizations l10n) {
    final shades = Shades.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (style, color, label) in [
              (ClayStyle.clay, const Color(0xFFE9E1D5), l10n.shareLookClay),
              (ClayStyle.night, const Color(0xFF0A0A0B), l10n.shareLookNight),
              (ClayStyle.accent, shades.accent, l10n.shareLookColor),
            ])
              _LookButton(
                color: color,
                label: label,
                selected: _style == style,
                onPressed: () => _change(() => _style = style),
              ),
            const Spacer(),
            for (final (frame, label) in [
              (ShareFrame.ring, l10n.shareWhole),
              (ShareFrame.near, l10n.shareNear),
            ])
              Flexible(
                flex: 3,
                child: Semantics(
                  button: true,
                  selected: _frame == frame,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Sizes.tapTarget / 2),
                    onTap: () => _change(() {
                      _frame = frame;
                      _turn = 0;
                    }),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: Sizes.tapTarget,
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: Space.s),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: EisnType.plain(
                          EisnType.body,
                          color: _frame == frame
                              ? EisnNight.text
                              : EisnNight.outline,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.s),
        NightButton(
          label: _sharing ? l10n.sharePreparing : l10n.shareButton,
          height: 56,
          onPressed: _sharing ? null : _share,
        ),
      ],
    );
  }
}

/// A page without a picture: what is the matter, and what to do.
class _Words extends StatelessWidget {
  const _Words(this.text, {this.button, this.onPressed});

  final String text;
  final String? button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(text, style: EisnType.plain(EisnType.lead)),
            if (button case final button?) ...[
              const SizedBox(height: Space.l),
              NightButton(label: button, onPressed: onPressed),
            ],
          ],
        ),
      ),
    ),
  );
}

class _LookButton extends StatelessWidget {
  const _LookButton({
    required this.color,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: InkResponse(
      onTap: onPressed,
      child: SizedBox.square(
        dimension: Sizes.tapTarget,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? EisnNight.text : Colors.transparent,
                width: 1.6,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: EisnNight.outline),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
