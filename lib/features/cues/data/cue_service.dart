import '../domain/cue.dart';

/// Tells the user about a [Cue] with sound and vibration, whatever the
/// screen shows. Used by the run session and by the guided training mode.
/// Never throws: a cue that fails must not stop a run.
abstract interface class CueService {
  /// Plays [cue] on the channels [settings] switch on. Returns when the
  /// cue has been started, not when it has finished.
  Future<void> play(Cue cue, CueSettings settings);

  /// Frees the audio resources.
  Future<void> dispose();
}

/// Plays the bell of a cue.
abstract interface class CueSound {
  Future<void> play(Cue cue);
  Future<void> dispose();
}

/// Vibrates the pattern of a cue.
abstract interface class CueHaptics {
  Future<void> play(Cue cue);
}

/// The [CueService] of the phone: sound and haptics on separate outputs,
/// each failing on its own.
class DeviceCueService implements CueService {
  DeviceCueService({required CueSound sound, required CueHaptics haptics})
    : _sound = sound,
      _haptics = haptics;

  final CueSound _sound;
  final CueHaptics _haptics;

  @override
  Future<void> play(Cue cue, CueSettings settings) async {
    await Future.wait([
      if (settings.sound) _guard(() => _sound.play(cue)),
      if (settings.haptics) _guard(() => _haptics.play(cue)),
    ]);
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // A broken speaker or vibrator is not worth a failed run.
    }
  }

  @override
  Future<void> dispose() => _guard(_sound.dispose);
}
