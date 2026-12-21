/// What kind of activity a workout read from Health Connect is.
///
/// Coarser than the source's activity types: it only has to be matched
/// against what the plan prescribes.
enum WorkoutKind {
  /// Outdoor or treadmill running.
  run,

  /// Weightlifting and other strength training.
  strength,

  /// Anything else, for example cycling or yoga.
  other,
}

/// One workout recorded by another app and shared through Health Connect.
/// Immutable.
final class HealthWorkout {
  const HealthWorkout({
    required this.uuid,
    required this.start,
    required this.end,
    required this.kind,
    required this.sourceName,
    this.distanceMeters,
    this.averageHeartRate,
  });

  /// Health Connect's id of the record. Stable across reads.
  final String uuid;

  final DateTime start;
  final DateTime end;
  final WorkoutKind kind;

  /// Name of the app that recorded the workout, for example its package.
  final String sourceName;

  /// Distance in metres, or null when the source gave none or the distance
  /// permission is missing.
  final int? distanceMeters;

  /// Average heart rate in beats per minute over the workout, or null when
  /// no heart rate was recorded or shared.
  final int? averageHeartRate;

  Duration get duration => end.difference(start);

  @override
  bool operator ==(Object other) =>
      other is HealthWorkout &&
      other.uuid == uuid &&
      other.start == start &&
      other.end == end &&
      other.kind == kind &&
      other.sourceName == sourceName &&
      other.distanceMeters == distanceMeters &&
      other.averageHeartRate == averageHeartRate;

  @override
  int get hashCode => Object.hash(
    uuid,
    start,
    end,
    kind,
    sourceName,
    distanceMeters,
    averageHeartRate,
  );
}
