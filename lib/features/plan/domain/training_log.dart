/// The pain traffic light after a session.
///
/// Green: no pain. Amber: mild pain that stays the same. Red: pain that
/// gets worse, stop. The three levels follow the rule in the plan domain
/// (`.claude/rules/domain.md`): the traffic light is a safety limit that
/// nothing but the user's own entry may change.
enum PainLevel {
  green,
  amber,
  red;

  /// Reads a level from its stored [name]. Throws [ArgumentError] for
  /// unknown names, so corrupt rows fail loudly instead of silently.
  static PainLevel parse(String name) => values.firstWhere(
    (level) => level.name == name,
    orElse: () => throw ArgumentError.value(name, 'name', 'unknown level'),
  );

  /// Whether the user should stop training. Only red does.
  bool get meansStop => this == red;
}

/// How a session ended: done or skipped.
enum LogOutcome {
  done,
  skipped;

  /// Reads an outcome from its stored [name]. Throws [ArgumentError] for
  /// unknown names.
  static LogOutcome parse(String name) => values.firstWhere(
    (outcome) => outcome.name == name,
    orElse: () => throw ArgumentError.value(name, 'name', 'unknown outcome'),
  );
}

/// What the user writes down after a session, in place of the fillable PDF
/// fields. Immutable. All values except [outcome] are optional.
///
/// The ranges are input sanity limits (a feel score from 1 to 10, a day
/// has 24 hours), not training rules. Values come from the user, never from
/// a model.
final class TrainingLog {
  const TrainingLog({
    required this.outcome,
    this.feel,
    this.sleepHours,
    this.pain,
    this.note,
    this.distanceMeters,
    this.durationMinutes,
  }) : assert(feel == null || (feel >= feelMin && feel <= feelMax)),
       assert(
         sleepHours == null || (sleepHours >= 0 && sleepHours <= sleepHoursMax),
       ),
       assert(
         distanceMeters == null ||
             (distanceMeters >= 0 && distanceMeters <= distanceMetersMax),
       ),
       assert(
         durationMinutes == null ||
             (durationMinutes >= 0 && durationMinutes <= durationMinutesMax),
       ),
       assert(note == null || note.length <= noteMaxLength);

  /// Lowest and highest feel score, 1 (bad) to 10 (great).
  static const feelMin = 1;
  static const feelMax = 10;

  /// Most hours of sleep that can be entered: one day.
  static const sleepHoursMax = 24.0;

  /// Longest session that can be entered: one day.
  static const durationMinutesMax = 24 * 60;

  /// Longest distance that can be entered: 1000 km.
  static const distanceMetersMax = 1000 * 1000;

  /// Longest note, in characters.
  static const noteMaxLength = 500;

  final LogOutcome outcome;

  /// How the session felt, [feelMin] to [feelMax].
  final int? feel;

  /// Hours slept before the session, for example 7.5.
  final double? sleepHours;

  final PainLevel? pain;
  final String? note;

  /// Manual distance until Health Connect delivers it (EIS-17).
  final int? distanceMeters;

  /// Manual duration until Health Connect delivers it (EIS-17).
  final int? durationMinutes;

  bool get isDone => outcome == LogOutcome.done;

  /// The same log with another [outcome]; everything else stays.
  TrainingLog withOutcome(LogOutcome outcome) => TrainingLog(
    outcome: outcome,
    feel: feel,
    sleepHours: sleepHours,
    pain: pain,
    note: note,
    distanceMeters: distanceMeters,
    durationMinutes: durationMinutes,
  );

  @override
  bool operator ==(Object other) =>
      other is TrainingLog &&
      other.outcome == outcome &&
      other.feel == feel &&
      other.sleepHours == sleepHours &&
      other.pain == pain &&
      other.note == note &&
      other.distanceMeters == distanceMeters &&
      other.durationMinutes == durationMinutes;

  @override
  int get hashCode => Object.hash(
    outcome,
    feel,
    sleepHours,
    pain,
    note,
    distanceMeters,
    durationMinutes,
  );
}
