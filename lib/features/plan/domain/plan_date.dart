/// A plain calendar date, the input and output unit of the plan engine.
///
/// The plan engine thinks in days, not instants. A [DateTime] carries a
/// time and a zone, so the same instant can be Thursday in UTC and Friday
/// on the phone. [PlanDate] has only year, month and day, so the engine
/// cannot read the wrong day. Convert at the edge with
/// [PlanDate.fromLocal] and [PlanDate.toLocalDateTime].
library;

/// An immutable calendar date without time or time zone.
///
/// Compared by value and ordered chronologically. All arithmetic runs on
/// UTC midnights internally, so a daylight saving change never yields a
/// 23 or 25 hour day.
final class PlanDate implements Comparable<PlanDate> {
  /// Creates the date [year]-[month]-[day].
  ///
  /// Throws [ArgumentError] for a date that does not exist, such as
  /// 2026-02-29 or month 13, instead of rolling over like [DateTime].
  PlanDate(this.year, this.month, this.day) {
    final utc = DateTime.utc(year, month, day);
    if (utc.year != year || utc.month != month || utc.day != day) {
      throw ArgumentError('$year-$month-$day is not a calendar date');
    }
  }

  /// The local calendar day of [time].
  ///
  /// A UTC [time] (for example `clock.now().toUtc()`) is converted to the
  /// device's local time first. Without this, 00:30 on a Friday in
  /// Central Europe would read as Thursday.
  factory PlanDate.fromLocal(DateTime time) {
    final local = time.isUtc ? time.toLocal() : time;
    return PlanDate(local.year, local.month, local.day);
  }

  /// Parses `yyyy-mm-dd`, the format of [toString].
  ///
  /// Throws [FormatException] for any other format or a date that does
  /// not exist.
  factory PlanDate.parse(String text) {
    final match = _isoDate.firstMatch(text);
    if (match == null) {
      throw FormatException('expected yyyy-mm-dd', text);
    }
    try {
      return PlanDate(
        int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3]!),
      );
    } on ArgumentError {
      throw FormatException('not a calendar date', text);
    }
  }

  factory PlanDate._fromUtc(DateTime utc) =>
      PlanDate(utc.year, utc.month, utc.day);

  static final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// Day of the week, [DateTime.monday] (1) to [DateTime.sunday] (7).
  int get weekday => _utc.weekday;

  /// The date [days] calendar days later, or earlier when negative.
  PlanDate addDays(int days) =>
      PlanDate._fromUtc(DateTime.utc(year, month, day + days));

  /// Calendar days from this date to [other]; negative when [other] is
  /// earlier.
  int daysUntil(PlanDate other) => other._utc.difference(_utc).inDays;

  bool isBefore(PlanDate other) => compareTo(other) < 0;

  bool isAfter(PlanDate other) => compareTo(other) > 0;

  /// This date at [hour]:[minute] local wall-clock time, for example to
  /// fill `TrainingSession.scheduledAt`.
  DateTime toLocalDateTime({int hour = 0, int minute = 0}) =>
      DateTime(year, month, day, hour, minute);

  @override
  int compareTo(PlanDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is PlanDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// `yyyy-mm-dd`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
