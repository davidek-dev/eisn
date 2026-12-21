import 'dart:math' as math;

/// One GPS reading. Location data is health data: never log it, never
/// commit it. Only the local database may persist it.
class PositionFix {
  const PositionFix({
    required this.latitude,
    required this.longitude,
    required this.time,
    this.accuracyMeters,
    this.altitudeMeters,
  });

  final double latitude;
  final double longitude;
  final DateTime time;

  /// Horizontal accuracy radius in metres, if the platform reports it.
  final double? accuracyMeters;
  final double? altitudeMeters;

  /// Great-circle distance to [other] in metres (haversine, mean Earth
  /// radius 6 371 008.8 m).
  double distanceTo(PositionFix other) {
    const radius = 6371008.8;
    final dLat = _rad(other.latitude - latitude);
    final dLon = _rad(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(latitude)) *
            math.cos(_rad(other.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * radius * math.asin(math.min(1.0, math.sqrt(a)));
  }

  static double _rad(double deg) => deg * math.pi / 180;
}

/// Source of position fixes. The real implementation arrives with the
/// location service; tests use a fake.
abstract interface class PositionSource {
  Stream<PositionFix> get fixes;
}
