import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/motion.dart';
import '../../core/design/startup_mark.dart';
import 'home_shell.dart';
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
class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key, this.home = const HomeShell()});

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

  bool _ready = false;
  bool _introDone = false;
  bool _overlayGone = false;

  @override
  void initState() {
    super.initState();
    _hold = ref.read(preloadHoldProvider);
  }

  @override
  void dispose() {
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

  void _onIntroFinished() {
    _introDone = true;
    _maybeFade();
  }

  void _maybeFade() {
    if (_ready && _introDone && !_fade.isAnimating && !_fade.isCompleted) {
      final reduced = MediaQuery.disableAnimationsOf(context);
      // The cross-fade is the one animation kept under reduced motion.
      _fade.duration = reduced ? Motion.fast : Motion.base;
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
          if (mounted) _maybeFade();
        });
      }
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (_ready) widget.home,
        if (!_overlayGone)
          IgnorePointer(
            ignoring: _fade.isAnimating,
            child: FadeTransition(
              key: StartupGate.overlayKey,
              opacity: ReverseAnimation(_fade),
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: StartupMark(
                  loading: !_ready,
                  onFinished: _onIntroFinished,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
