/// Which session the guided mode walks through. The doses come from
/// today's plan.
enum GuidedTarget {
  /// Today's morning routine (mobility and core).
  morningRoutine('morning-routine'),

  /// The strength exercises after today's run.
  strength('strength');

  const GuidedTarget(this.path);

  /// Segment of the route.
  final String path;

  /// The target of a route [segment], or null when unknown.
  static GuidedTarget? fromPath(String segment) {
    for (final target in values) {
      if (target.path == segment) return target;
    }
    return null;
  }
}
