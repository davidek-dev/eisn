/// What a guided training goes through.
enum GuidedKind {
  /// The morning routine of today. Finished exercises are ticked in the
  /// plan.
  routine,

  /// What follows today's run: stretching or runner strength. Part of the
  /// run, so nothing extra is stored.
  followUp,

  /// The runner strength block on its own. Stored as a session of today.
  strength,

  /// One exercise of the library with its default dose. Nothing is stored.
  exercise,
}

/// Identifies a guided training, for example in a route. Compared by value.
final class GuidedSource {
  const GuidedSource._(this.kind, [this.exerciseId]);

  /// One exercise of the library.
  const GuidedSource.exercise(String id) : this._(GuidedKind.exercise, id);

  /// Reads a source from its [key]. Everything that is not a block is the
  /// id of an exercise; ids are snake_case and never clash with a block.
  factory GuidedSource.fromKey(String key) => switch (key) {
    'routine' => routine,
    'follow-up' => followUp,
    'strength-block' => strength,
    _ => GuidedSource.exercise(key),
  };

  static const routine = GuidedSource._(GuidedKind.routine);
  static const followUp = GuidedSource._(GuidedKind.followUp);
  static const strength = GuidedSource._(GuidedKind.strength);

  final GuidedKind kind;

  /// Set for [GuidedKind.exercise] only.
  final String? exerciseId;

  /// The path segment of this source, read back by [GuidedSource.fromKey].
  String get key => switch (kind) {
    GuidedKind.routine => 'routine',
    GuidedKind.followUp => 'follow-up',
    GuidedKind.strength => 'strength-block',
    GuidedKind.exercise => exerciseId!,
  };

  @override
  bool operator ==(Object other) =>
      other is GuidedSource &&
      other.kind == kind &&
      other.exerciseId == exerciseId;

  @override
  int get hashCode => Object.hash(kind, exerciseId);
}
