import 'package:audioplayers/audioplayers.dart';

import '../domain/cue.dart';
import 'cue_service.dart';

/// Plays the bundled bells with `audioplayers`.
///
/// The audio context asks Android for transient focus that lets other apps
/// duck: music and podcasts get quieter for the second of the bell and
/// then continue. The usage is "assistance sonification", so the bell is
/// not treated as media and works with the screen off while the run's
/// foreground service keeps the app alive.
class AudioCueSound implements CueSound {
  AudioPlayer? _player;

  static final AudioContext _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
      options: const {AVAudioSessionOptions.duckOthers},
    ),
  );

  static String assetFor(Cue cue) => switch (cue) {
    Cue.run => 'sounds/cue_run.m4a',
    Cue.walk => 'sounds/cue_walk.m4a',
    Cue.finish => 'sounds/cue_finish.m4a',
  };

  // Created on first use, so starting the app never touches the plugin.
  Future<AudioPlayer> _ready() async {
    final existing = _player;
    if (existing != null) return existing;
    final player = AudioPlayer();
    await player.setAudioContext(_context);
    // Releasing at the end gives the audio focus back, so music is
    // restored to full volume.
    await player.setReleaseMode(ReleaseMode.release);
    return _player = player;
  }

  @override
  Future<void> play(Cue cue) async {
    final player = await _ready();
    await player.play(AssetSource(assetFor(cue)));
  }

  @override
  Future<void> dispose() async {
    final player = _player;
    _player = null;
    await player?.dispose();
  }
}
