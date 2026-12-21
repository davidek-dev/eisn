/// Whether the runner is running or walking.
enum RunPhase { run, walk }

/// One block of a run/walk session.
class IntervalSegment {
  const IntervalSegment(this.phase, this.duration);

  final RunPhase phase;
  final Duration duration;

  @override
  bool operator ==(Object other) =>
      other is IntervalSegment &&
      other.phase == phase &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(phase, duration);
}

/// Where in the plan a given moment falls.
class IntervalPosition {
  const IntervalPosition({
    required this.segmentIndex,
    required this.segment,
    required this.remaining,
  });

  final int segmentIndex;
  final IntervalSegment segment;

  /// Time left in this segment.
  final Duration remaining;

  RunPhase get phase => segment.phase;
}

/// The run/walk structure of one session, independent of the training
/// plan. The plan engine feeds it later; this class only knows blocks of
/// time.
class IntervalPlan {
  IntervalPlan(List<IntervalSegment> segments)
    : assert(segments.every((s) => s.duration > Duration.zero)),
      segments = List.unmodifiable(segments);

  /// [run] then [walk], [repeats] times, optionally after a walking
  /// [warmUp] and before a walking [coolDown].
  factory IntervalPlan.repeated({
    required Duration run,
    required Duration walk,
    required int repeats,
    Duration warmUp = Duration.zero,
    Duration coolDown = Duration.zero,
  }) {
    assert(repeats > 0);
    return IntervalPlan([
      if (warmUp > Duration.zero) IntervalSegment(RunPhase.walk, warmUp),
      for (var i = 0; i < repeats; i++) ...[
        IntervalSegment(RunPhase.run, run),
        if (walk > Duration.zero) IntervalSegment(RunPhase.walk, walk),
      ],
      if (coolDown > Duration.zero) IntervalSegment(RunPhase.walk, coolDown),
    ]);
  }

  /// A plan without intervals: one continuous run that never ends by
  /// itself.
  static final IntervalPlan none = IntervalPlan(const []);

  final List<IntervalSegment> segments;

  bool get isEmpty => segments.isEmpty;

  Duration get totalDuration =>
      segments.fold(Duration.zero, (sum, s) => sum + s.duration);

  /// Active time at which the segment [index] begins.
  Duration startOf(int index) {
    RangeError.checkValidIndex(index, segments, 'index');
    var start = Duration.zero;
    for (var i = 0; i < index; i++) {
      start += segments[i].duration;
    }
    return start;
  }

  /// Position at [elapsed] active time, or null when the plan is empty or
  /// already finished.
  IntervalPosition? positionAt(Duration elapsed) {
    var start = Duration.zero;
    for (var i = 0; i < segments.length; i++) {
      final end = start + segments[i].duration;
      if (elapsed < end) {
        return IntervalPosition(
          segmentIndex: i,
          segment: segments[i],
          remaining: end - elapsed,
        );
      }
      start = end;
    }
    return null;
  }

  /// True once [elapsed] is at or past the end of a non-empty plan.
  bool isCompleteAt(Duration elapsed) =>
      segments.isNotEmpty && elapsed >= totalDuration;
}
