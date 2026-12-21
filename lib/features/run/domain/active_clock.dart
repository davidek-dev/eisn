/// Active time of a session: the time that ran, without pauses.
///
/// Immutable; every method returns a new clock and takes the current time
/// as an argument, so the logic is deterministic. Shared by the guided
/// training mode. The run session keeps its own copy of this logic until
/// it adopts this class (follow-up, after EIS-102 has merged).
class ActiveClock {
  const ActiveClock._(this._before, this._resumedAt);

  /// A clock that has not started: no active time, not running.
  const ActiveClock.stopped() : this._(Duration.zero, null);

  final Duration _before;
  final DateTime? _resumedAt;

  bool get isRunning => _resumedAt != null;

  /// Active time at [now]. A [now] before the last resume counts as zero
  /// extra time, so a clock that jumps back never runs backwards.
  Duration elapsed(DateTime now) {
    final resumedAt = _resumedAt;
    if (resumedAt == null) return _before;
    final extra = now.difference(resumedAt);
    return _before + (extra.isNegative ? Duration.zero : extra);
  }

  /// Starts or resumes at [now]. Does nothing while running.
  ActiveClock resume(DateTime now) =>
      isRunning ? this : ActiveClock._(_before, now);

  /// Stops at [now], keeping the active time. Does nothing when stopped.
  ActiveClock pause(DateTime now) =>
      isRunning ? ActiveClock._(elapsed(now), null) : this;

  /// The same clock with [to] as its active time at [now], for jumping to
  /// the start of another step.
  ActiveClock seek(Duration to, DateTime now) =>
      ActiveClock._(to, isRunning ? now : null);
}
