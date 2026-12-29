import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dot_digits.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/run_interval_plan.dart';
import 'live_run_active.dart';

/// Before the run: what is planned, and after tapping start a countdown
/// from three, so the phone can go into the pocket.
class LiveRunReady extends StatefulWidget {
  const LiveRunReady({
    super.key,
    required this.plan,
    required this.title,
    required this.onClose,
    required this.onPrepare,
    required this.onStart,
    required this.onCount,
  });

  final IntervalPlan plan;
  final String title;
  final VoidCallback onClose;

  /// Asks for the location. The countdown only starts when it returns true.
  final Future<bool> Function() onPrepare;
  final Future<void> Function() onStart;

  /// Three, two, one: called for each.
  final VoidCallback onCount;

  @override
  State<LiveRunReady> createState() => _LiveRunReadyState();
}

class _LiveRunReadyState extends State<LiveRunReady> {
  Timer? _timer;

  /// 3, 2, 1, then 0 while the run starts. Null before the countdown.
  int? _count;
  bool _preparing = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _go() async {
    if (_preparing || _count != null) return;
    _preparing = true;
    final ready = await widget.onPrepare();
    _preparing = false;
    if (!ready || !mounted) return;
    setState(() => _count = 3);
    widget.onCount();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final next = _count! - 1;
      setState(() => _count = next);
      if (next > 0) {
        widget.onCount();
        return;
      }
      timer.cancel();
      unawaited(widget.onStart());
    });
  }

  void _wait() {
    _timer?.cancel();
    setState(() => _count = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final count = _count;
    if (count == null) {
      final minutes = (widget.plan.totalDuration.inSeconds / 60).round();
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(nightGutter, Space.s, nightGutter, Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NightHead(
                  title: widget.title,
                  actions: [
                    EisnIconButton(
                      icon: EisnGlyphs.close,
                      label: l10n.commonClose,
                      color: EisnNight.quiet,
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: widget.plan.isEmpty
                        ? const SizedBox.shrink()
                        : DotPicture(
                            size: const Size.square(340),
                            label: l10n.planRunSubtitle(minutes),
                            dots: planRing(
                              widget.plan,
                              -1,
                              done: ink.accent,
                              next: ink.accent,
                              here: ink.accent,
                              quiet: ink.accentLow,
                            ),
                            child: Column(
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
                ),
                Text(
                  l10n.runReadyHint,
                  textAlign: TextAlign.center,
                  style: EisnType.plain(
                    EisnType.small,
                    color: EisnNight.quiet,
                  ),
                ),
                const SizedBox(height: Space.m),
                NightButton(
                  label: l10n.runLiveStart,
                  icon: EisnGlyphs.play,
                  color: ink.accent,
                  ink: ink.ground,
                  height: 84,
                  onPressed: _go,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: ink.accent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(nightGutter, Space.l, nightGutter, Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  count == 0 ? l10n.runCountGo : l10n.runCountReady,
                  style: EisnType.thin(
                    EisnType.recordHead,
                    color: ink.ground,
                  ).copyWith(fontWeight: FontWeight.w300),
                ),
              ),
              Expanded(
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    label: count == 0 ? l10n.runCountGo : '$count',
                    child: DotPicture(
                      size: const Size(348, 488),
                      dots: [
                        for (var r = 0; r < 7; r++)
                          for (var c = 0; c < 5; c++)
                            if (count == 0)
                              Dot(
                                34 + c * 70,
                                34 + r * 70,
                                33 -
                                    math.sqrt(
                                          math.pow(r - 3, 2) +
                                              math.pow(c - 2, 2),
                                        ) *
                                        5.5,
                                EisnNight.text,
                              )
                            else if (DotDigits.lit('$count', r, c))
                              Dot(34 + c * 70, 34 + r * 70, 31, ink.ground)
                            else
                              Dot(
                                34 + c * 70,
                                34 + r * 70,
                                5,
                                ink.onAccentNext,
                              ),
                      ],
                    ),
                  ),
                ),
              ),
              NightButton(
                label: l10n.runCountWait,
                outlined: true,
                ink: ink.ground,
                height: 84,
                onPressed: count == 0 ? null : _wait,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
