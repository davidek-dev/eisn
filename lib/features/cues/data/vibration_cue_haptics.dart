import 'package:vibration/vibration.dart';

import '../domain/cue.dart';
import 'cue_service.dart';

/// Vibrates with the `vibration` package. Unlike Flutter's own
/// `HapticFeedback` it uses the phone's vibrator, so it also works with the
/// screen off and the app in the background.
///
/// Patterns are off/on pairs in milliseconds: run is two short pulses,
/// walk one long pulse, finish three rising pulses, a kilometre three light
/// taps, so they can be told apart in a pocket.
class VibrationCueHaptics implements CueHaptics {
  static List<int> patternFor(Cue cue) => switch (cue) {
    Cue.run => const [0, 90, 90, 90],
    Cue.walk => const [0, 300],
    Cue.finish => const [0, 90, 90, 90, 90, 260],
    Cue.count => const [0, 40],
    Cue.kilometre => const [0, 60, 120, 60, 120, 60],
    // Swells with the notes and lands on the last one.
    Cue.goal => const [0, 20, 70, 30, 60, 40, 180, 220],
  };

  @override
  Future<void> play(Cue cue) async {
    if (!await Vibration.hasVibrator()) return;
    await Vibration.vibrate(pattern: patternFor(cue));
  }
}
