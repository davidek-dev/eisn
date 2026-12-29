import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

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
  Future<AudioPlayer>? _player;

  @visibleForTesting
  static final AudioContext context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.duckOthers},
    ),
  );

  static String assetFor(Cue cue) => switch (cue) {
    Cue.run => 'sounds/cue_run.m4a',
    Cue.walk => 'sounds/cue_walk.m4a',
    Cue.finish => 'sounds/cue_finish.m4a',
    Cue.count => 'sounds/cue_count.m4a',
    Cue.kilometre => 'sounds/cue_kilometre.m4a',
    Cue.goal => 'sounds/cue_goal.m4a',
  };

  // Created on first use, so starting the app never touches the plugin.
  // The future is cached, so quick taps share one player.
  Future<AudioPlayer> _ready() => _player ??= _create();

  Future<AudioPlayer> _create() async {
    final player = AudioPlayer();
    await player.setAudioContext(context);
    // Releasing at the end gives the audio focus back, so music is
    // restored to full volume.
    await player.setReleaseMode(ReleaseMode.release);
    return player;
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
    await (await player)?.dispose();
  }
}
