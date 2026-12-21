import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';
import '../../core/design/startup_mark.dart';
import '../calendar/presentation/calendar_sync_provider.dart';
import 'presentation/startup_providers.dart';

/// Plays the startup animation over the home screen and fades it out once
/// the intro is over and the preload tasks are done.
///
/// The home screen is built as soon as the preload is done, under the
/// animation, so the cross-fade shows a finished screen. If the preload is
/// still running when the intro ends, the dot pulses as a loader. The
/// preload is capped by `preloadTimeout`, so this cannot hang. With
/// reduced motion the animation is replaced by the static e. of the
/// splash and a short fade ([Motion.fast]).
///
/// When both are true, the intro is over and the preload is done, the
/// finished wordmark stays alone for [Motion.startupHold] before the
/// cross-fade. The hold never starts earlier, so it hides no loading time,
/// and a tap or reduced motion skips it. There is no hold when the loader
/// was shown: the user has waited already, so the hold would only add to
/// it. A pointer-down during the hold skips it too, also the start of a
/// scroll or a long press; for a splash that is the wanted answer.
class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key, required this.home});

  final Widget home;

  /// Key of the animation overlay, for tests.
  @visibleForTesting
  static const Key overlayKey = ValueKey('startup-overlay');

  @override
  ConsumerState<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends ConsumerState<StartupGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(vsync: this)
    ..addStatusListener(_onFadeStatus);

  // Kept in a field: `ref` is unsafe to read in `dispose`.
  late final PreloadHold _hold;

  ProviderSubscription<Object?>? _calendarSync;

  bool _ready = false;
  bool _introDone = false;
  bool _overlayGone = false;
  bool _skipped = false;

  /// The intro ended before the preload: the loader was shown.
  bool _waited = false;

  /// Share of the fade controller's run that is the hold, 0 to 1.
  double _holdShare = 0;

  @override
  void initState() {
    super.initState();
    _hold = ref.read(preloadHoldProvider);
  }

  @override
  void dispose() {
    _calendarSync?.close();
    _hold.release();
    _fade.dispose();
    super.dispose();
  }

  void _onFadeStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      // The home screen is mounted and listening itself now.
      _hold.release();
      setState(() => _overlayGone = true);
    }
  }

  void _skipHold() {
    if (!_fade.isAnimating || _fade.value >= _holdShare) return;
    // Jump to the start of the visible fade; setting the value stops the run.
    _fade.value = _holdShare;
    _fade.forward();
  }

  void _onIntroSkipped() => _skipped = true;

  void _onIntroFinished() {
    _introDone = true;
    _waited = !_ready;
    _maybeFade();
  }

  void _maybeFade() {
    if (_ready && _introDone && !_fade.isAnimating && !_fade.isCompleted) {
      final reduced = MediaQuery.disableAnimationsOf(context);
      // The cross-fade is the one animation kept under reduced motion.
      final fade = reduced ? Motion.fast : Motion.startupFade;
      final hold = reduced || _skipped || _waited
          ? Duration.zero
          : Motion.startupHold;
      _fade.duration = hold + fade;
      // Rebuild so the opacity below follows the new hold share.
      setState(() {
        _holdShare = hold.inMicroseconds / _fade.duration!.inMicroseconds;
      });
      _fade.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch only until the preload is done: later invalidations must not
    // bring the loader back. A failed preload still counts as done, it
    // never throws and reports what failed.
    if (!_ready) {
      final ready = ref.watch(appReadyProvider);
      if (!ready.isLoading) {
        _ready = true;
        final report = ready.value;
        if (kDebugMode && report != null && !report.isClean) {
          debugPrint('startup preload: ${report.describe()}');
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _maybeFade();
          // The calendar sync starts after the first frame, never in the
          // way of the startup. The subscription keeps it following the plan.
          _calendarSync ??= ref.listenManual(calendarSyncProvider, (_, _) {});
        });
      }
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (_ready) widget.home,
        if (!_overlayGone)
          // During the hold the overlay absorbs taps, and a tap skips the
          // rest of the hold. Once the fade is visible, taps pass through.
          AnimatedBuilder(
            animation: _fade,
            builder: (context, child) {
              final passThrough =
                  _fade.isAnimating && _fade.value >= _holdShare;
              // The same window hides home from screen readers.
              return BlockSemantics(
                blocking: !passThrough,
                child: IgnorePointer(
                  ignoring: passThrough,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (_) => _skipHold(),
                    child: child,
                  ),
                ),
              );
            },
            child: FadeTransition(
              key: StartupGate.overlayKey,
              // Fully opaque during the hold, then eased out.
              opacity: ReverseAnimation(
                _fade.drive(
                  CurveTween(
                    curve: Interval(_holdShare, 1, curve: Motion.move),
                  ),
                ),
              ),
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: StartupMark(
                  loading: !_ready,
                  onFinished: _onIntroFinished,
                  onSkipped: _onIntroSkipped,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
