/// A body weight measurement. Immutable.
final class WeightSample {
  const WeightSample({required this.measuredAt, required this.kilograms});

  final DateTime measuredAt;
  final double kilograms;

  @override
  bool operator ==(Object other) =>
      other is WeightSample &&
      other.measuredAt == measuredAt &&
      other.kilograms == kilograms;

  @override
  int get hashCode => Object.hash(measuredAt, kilograms);
}

/// A body fat measurement. Immutable.
final class BodyFatSample {
  const BodyFatSample({required this.measuredAt, required this.percent});

  final DateTime measuredAt;

  /// Body fat in percent of body mass, 0 to 100.
  final double percent;

  @override
  bool operator ==(Object other) =>
      other is BodyFatSample &&
      other.measuredAt == measuredAt &&
      other.percent == percent;

  @override
  int get hashCode => Object.hash(measuredAt, percent);
}

/// One night's sleep as recorded by a watch or tracker. Immutable.
final class SleepSession {
  const SleepSession({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  /// From falling asleep to waking up, awake periods in between included.
  Duration get duration => end.difference(start);

  @override
  bool operator ==(Object other) =>
      other is SleepSession && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
