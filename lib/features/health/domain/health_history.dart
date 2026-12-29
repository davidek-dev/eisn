import '../../plan/domain/plan_date.dart';

/// What a stored body value is.
enum HealthSampleKind {
  /// Kilograms.
  weight,

  /// Percent of the body weight.
  bodyFat,

  /// Hours of one sleep session, stored at its end.
  sleep,

  /// How rested the owner felt in the morning, 1 to 5.
  rested,
}

final class HealthSample {
  const HealthSample(this.kind, this.at, this.value);

  final HealthSampleKind kind;
  final DateTime at;
  final double value;
}

/// One value per day, oldest first.
typedef DayValue = ({PlanDate day, double value});

/// Everything the app knows about body and recovery. Immutable.
final class HealthHistory {
  HealthHistory(Iterable<HealthSample> samples)
    : weight = _latestPerDay(samples, HealthSampleKind.weight),
      bodyFat = _latestPerDay(samples, HealthSampleKind.bodyFat),
      rested = _latestPerDay(samples, HealthSampleKind.rested),
      sleep = _sumPerDay(samples, HealthSampleKind.sleep);

  static final empty = HealthHistory(const []);

  final List<DayValue> weight;
  final List<DayValue> bodyFat;
  final List<DayValue> rested;

  /// Hours per night, by the day the owner woke up. Naps count too.
  final List<DayValue> sleep;

  /// How rested the owner felt on [day], 1 to 5, or null.
  int? restedOn(PlanDate day) =>
      rested.where((v) => v.day == day).lastOrNull?.value.round();

  /// Nights with both hours and a feeling, oldest first.
  List<({PlanDate day, double hours, int rested})> get nights {
    final felt = {for (final v in rested) v.day: v.value.round()};
    return [
      for (final v in sleep)
        if (felt[v.day] case final r?) (day: v.day, hours: v.value, rested: r),
    ];
  }

  /// The hours from which the owner mostly feels rested (4 or 5 of 5): the
  /// middle between the average short and the average good night. Null until
  /// there are at least three nights on both sides, and when good nights are
  /// not longer than bad ones.
  double? get restedFromHours {
    final good = [
      for (final n in nights)
        if (n.rested >= 4) n.hours,
    ];
    final bad = [
      for (final n in nights)
        if (n.rested <= 3) n.hours,
    ];
    if (good.length < 3 || bad.length < 3) return null;
    double mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;
    final g = mean(good), b = mean(bad);
    return g > b ? (g + b) / 2 : null;
  }

  static List<DayValue> _latestPerDay(
    Iterable<HealthSample> samples,
    HealthSampleKind kind,
  ) {
    final sorted = samples.where((s) => s.kind == kind).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final days = <PlanDate, double>{};
    for (final s in sorted) {
      days[PlanDate.fromLocal(s.at)] = s.value;
    }
    return List.unmodifiable([
      for (final e in days.entries) (day: e.key, value: e.value),
    ]);
  }

  static List<DayValue> _sumPerDay(
    Iterable<HealthSample> samples,
    HealthSampleKind kind,
  ) {
    final sorted = samples.where((s) => s.kind == kind).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final days = <PlanDate, double>{};
    for (final s in sorted) {
      final day = PlanDate.fromLocal(s.at);
      days[day] = (days[day] ?? 0) + s.value;
    }
    return List.unmodifiable([
      for (final e in days.entries) (day: e.key, value: e.value),
    ]);
  }
}
