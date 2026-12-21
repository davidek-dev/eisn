/// What kind of training a session is.
enum SessionKind {
  run,
  strength,
  mobility;

  /// Reads a kind from its stored [name]. Throws [ArgumentError] for
  /// unknown names, so corrupt rows fail loudly instead of silently.
  static SessionKind parse(String name) => SessionKind.values.firstWhere(
    (kind) => kind.name == name,
    orElse: () => throw ArgumentError.value(name, 'name', 'unknown kind'),
  );
}

/// One planned or completed training session. Immutable.
final class TrainingSession {
  const TrainingSession({
    required this.id,
    required this.scheduledAt,
    required this.kind,
    required this.title,
    this.plannedMinutes,
    this.completedAt,
  });

  final int id;
  final DateTime scheduledAt;
  final SessionKind kind;
  final String title;
  final int? plannedMinutes;
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;

  @override
  bool operator ==(Object other) =>
      other is TrainingSession &&
      other.id == id &&
      other.scheduledAt == scheduledAt &&
      other.kind == kind &&
      other.title == title &&
      other.plannedMinutes == plannedMinutes &&
      other.completedAt == completedAt;

  @override
  int get hashCode =>
      Object.hash(id, scheduledAt, kind, title, plannedMinutes, completedAt);
}
