import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'audio_cue_sound.dart';
import 'cue_service.dart';
import 'vibration_cue_haptics.dart';

part 'cue_providers.g.dart';

/// The cues of the phone. Override in tests with a fake.
@Riverpod(keepAlive: true)
CueService cueService(Ref ref) {
  final service = DeviceCueService(
    sound: AudioCueSound(),
    haptics: VibrationCueHaptics(),
  );
  ref.onDispose(service.dispose);
  return service;
}
