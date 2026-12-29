import '../../run/domain/run_interval_plan.dart';
import '../../run/domain/run_session.dart';

/// A moment the user is told about without looking at the screen.
enum Cue {
  /// Switch to running (or to the next work step).
  run,

  /// Switch to walking (or to rest).
  walk,

  /// The plan is done.
  finish,

  /// Three, two, one before the start.
  count,

  /// One more kilometre is done.
  kilometre,

  /// A new goal is reached.
  goal,
}

/// The cue a run event calls for, or null when it is silent.
///
/// Shared by the run screen and the guided training mode, so both sound
/// the same.
Cue? cueForRunEvent(RunEvent event) => switch (event) {
  PhaseChanged(:final phase) => phase == RunPhase.walk ? Cue.walk : Cue.run,
  PlanCompleted() => Cue.finish,
};

/// Which channels a cue uses. Both can be off: then cues are silent.
class CueSettings {
  const CueSettings({this.sound = true, this.haptics = true});

  /// Play the bell.
  final bool sound;

  /// Vibrate.
  final bool haptics;

  CueSettings copyWith({bool? sound, bool? haptics}) =>
      CueSettings(sound: sound ?? this.sound, haptics: haptics ?? this.haptics);

  @override
  bool operator ==(Object other) =>
      other is CueSettings && other.sound == sound && other.haptics == haptics;

  @override
  int get hashCode => Object.hash(sound, haptics);
}
