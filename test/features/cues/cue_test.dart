import 'dart:io';

import 'package:eisn/features/cues/data/audio_cue_sound.dart';
import 'package:eisn/features/cues/data/cue_service.dart';
import 'package:eisn/features/cues/data/vibration_cue_haptics.dart';
import 'package:eisn/features/cues/domain/cue.dart';
import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sound implements CueSound {
  final played = <Cue>[];
  bool fail = false;
  bool disposed = false;

  @override
  Future<void> play(Cue cue) async {
    if (fail) throw StateError('no speaker');
    played.add(cue);
  }

  @override
  Future<void> dispose() async => disposed = true;
}

class _Haptics implements CueHaptics {
  final played = <Cue>[];

  @override
  Future<void> play(Cue cue) async => played.add(cue);
}

void main() {
  group('cueForRunEvent', () {
    test('maps phase changes and the end of the plan', () {
      expect(
        cueForRunEvent(
          const PhaseChanged(segmentIndex: 1, phase: RunPhase.run),
        ),
        Cue.run,
      );
      expect(
        cueForRunEvent(
          const PhaseChanged(segmentIndex: 2, phase: RunPhase.walk),
        ),
        Cue.walk,
      );
      expect(cueForRunEvent(const PlanCompleted()), Cue.finish);
    });
  });

  group('DeviceCueService', () {
    late _Sound sound;
    late _Haptics haptics;
    late DeviceCueService service;

    setUp(() {
      sound = _Sound();
      haptics = _Haptics();
      service = DeviceCueService(sound: sound, haptics: haptics);
    });

    test('uses both channels by default', () async {
      await service.play(Cue.run, const CueSettings());

      expect(sound.played, [Cue.run]);
      expect(haptics.played, [Cue.run]);
    });

    test('skips the channels that are switched off', () async {
      await service.play(Cue.walk, const CueSettings(sound: false));
      await service.play(Cue.finish, const CueSettings(haptics: false));

      expect(haptics.played, [Cue.walk]);
      expect(sound.played, [Cue.finish]);
    });

    test('is silent with both channels off', () async {
      await service.play(
        Cue.run,
        const CueSettings(sound: false, haptics: false),
      );

      expect(sound.played, isEmpty);
      expect(haptics.played, isEmpty);
    });

    test('a failing sound does not stop the vibration or throw', () async {
      sound.fail = true;

      await service.play(Cue.run, const CueSettings());

      expect(haptics.played, [Cue.run]);
    });

    test('dispose frees the sound', () async {
      await service.dispose();

      expect(sound.disposed, isTrue);
    });
  });

  group('assets and patterns', () {
    test('the audio context passes the plugin asserts', () {
      // Asserts are on in tests, so an invalid combination throws here
      // instead of silently muting the bell in debug builds.
      expect(AudioCueSound.context.android.audioFocus, isNotNull);
    });

    test('every cue has a bundled sound file', () {
      for (final cue in Cue.values) {
        expect(
          File('assets/${AudioCueSound.assetFor(cue)}').existsSync(),
          isTrue,
          reason: '$cue',
        );
      }
    });

    test('the three vibration patterns differ and start without delay', () {
      final patterns = [
        for (final cue in Cue.values) VibrationCueHaptics.patternFor(cue),
      ];
      expect(patterns.toSet(), hasLength(3));
      for (final pattern in patterns) {
        expect(pattern.first, 0);
        expect(pattern.length.isEven, isTrue);
      }
    });
  });
}
