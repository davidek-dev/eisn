import 'dart:math' as math;

import 'position_fix.dart';
import 'run_interval_plan.dart';

enum RunSessionState { idle, running, paused, finished }

/// Something the UI or the cue engine should react to.
sealed class RunEvent {
  const RunEvent();
}

/// The plan moved to a new segment (a run/walk switch).
class PhaseChanged extends RunEvent {
  const PhaseChanged({required this.segmentIndex, required this.phase});
  final int segmentIndex;
  final RunPhase phase;
}

/// The last segment of the plan has ended.
class PlanCompleted extends RunEvent {
  const PlanCompleted();
}

/// Tunable thresholds for turning raw fixes into distance.
class FixFilter {
  const FixFilter({
    this.maxAccuracyMeters = 25,
    this.minStepMeters = 3,
    this.maxSpeedMetersPerSecond = 12,
  });

  /// Fixes less accurate than this are dropped.
  final double maxAccuracyMeters;

  /// Moves shorter than this are treated as GPS jitter; the anchor stays
  /// put so slow real movement still adds up.
  final double minStepMeters;

  /// Moves implying a higher speed are GPS jumps (43 km/h is well beyond
  /// any runner).
  final double maxSpeedMetersPerSecond;
}

/// Immutable state of one run. Every method returns a new session; time
/// is always passed in so the logic is deterministic.
class RunSession {
  const RunSession._({
    required this.state,
    required this.plan,
    required this.filter,
    this.startedAt,
    this.finishedAt,
    this.resumedAt,
    this.activeBeforeResume = Duration.zero,
    this.route = const [],
    this.distanceMeters = 0,
    this.lastSegmentIndex,
    this.events = const [],
    this.newStretch = true,
    this.stretchStart = 0,
    this.speedRejects = 0,
    this.lastJump,
  });

  factory RunSession.idle({
    IntervalPlan? plan,
    FixFilter filter = const FixFilter(),
  }) => RunSession._(
    state: RunSessionState.idle,
    plan: plan ?? IntervalPlan.none,
    filter: filter,
  );

  final RunSessionState state;
  final IntervalPlan plan;
  final FixFilter filter;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime? resumedAt;
  final Duration activeBeforeResume;

  /// Accepted fixes while running, in order. Kept so the route can be
  /// stored later. Contains location data: never log it.
  final List<PositionFix> route;
  final double distanceMeters;
  final int? lastSegmentIndex;

  /// True until the next accepted fix: that fix starts a new stretch and
  /// adds no distance (set at start, after a resume and after a GPS jump).
  final bool newStretch;

  /// Index in [route] where the current stretch begins. Pace never looks
  /// back past it.
  final int stretchStart;

  /// Consecutive fixes rejected as implausible jumps.
  final int speedRejects;

  /// Last fix rejected as a jump; later jumps only count as a streak when
  /// they agree with it.
  final PositionFix? lastJump;

  /// Events produced by the last transition only. Each call replaces them,
  /// so read them after every call or they are lost.
  final List<RunEvent> events;

  /// Moving time: running time without pauses.
  Duration movingTimeAt(DateTime now) {
    if (state == RunSessionState.running && resumedAt != null) {
      final extra = now.difference(resumedAt!);
      return activeBeforeResume + (extra.isNegative ? Duration.zero : extra);
    }
    return activeBeforeResume;
  }

  /// Average pace in seconds per kilometre, null before 10 m of distance.
  double? averagePaceSecPerKm(DateTime now) {
    if (distanceMeters < 10) return null;
    return movingTimeAt(now).inMicroseconds / 1e6 / (distanceMeters / 1000);
  }

  /// Pace over the last [window] of accepted fixes (sec/km), null when
  /// there is not enough data, when the runner has not moved for longer
  /// than [window] (standing still) or right after a pause.
  double? currentPaceSecPerKm(
    DateTime now, {
    Duration window = const Duration(seconds: 30),
  }) {
    if (route.length - stretchStart < 2) return null;
    final last = route.last;
    if (now.difference(last.time) > window) return null;
    var meters = 0.0;
    var i = route.length - 1;
    while (i > stretchStart &&
        last.time.difference(route[i - 1].time) <= window) {
      meters += route[i].distanceTo(route[i - 1]);
      i--;
    }
    // Include the step that crosses the window start for stability.
    if (i > stretchStart && meters < 10) {
      meters += route[i].distanceTo(route[i - 1]);
      i--;
    }
    final seconds = last.time.difference(route[i].time).inMicroseconds / 1e6;
    if (meters < 10 || seconds <= 0) return null;
    return seconds / (meters / 1000);
  }

  IntervalPosition? intervalAt(DateTime now) =>
      plan.positionAt(movingTimeAt(now));

  RunSession start(DateTime now) {
    if (state != RunSessionState.idle) return _copy(events: const []);
    final first = plan.positionAt(Duration.zero);
    return _copy(
      state: RunSessionState.running,
      startedAt: now,
      resumedAt: now,
      lastSegmentIndex: first?.segmentIndex,
      events: [
        if (first != null)
          PhaseChanged(segmentIndex: first.segmentIndex, phase: first.phase),
      ],
    );
  }

  RunSession pause(DateTime now) {
    if (state != RunSessionState.running) return _copy(events: const []);
    return _copy(
      state: RunSessionState.paused,
      activeBeforeResume: movingTimeAt(now),
      clearResumedAt: true,
      events: const [],
    );
  }

  RunSession resume(DateTime now) {
    if (state != RunSessionState.paused) return _copy(events: const []);
    return _copy(
      state: RunSessionState.running,
      resumedAt: now,
      newStretch: true,
      events: const [],
    );
  }

  RunSession finish(DateTime now) {
    if (state != RunSessionState.running && state != RunSessionState.paused) {
      return _copy(events: const []);
    }
    return _copy(
      state: RunSessionState.finished,
      activeBeforeResume: movingTimeAt(now),
      finishedAt: now,
      clearResumedAt: true,
      events: const [],
    );
  }

  /// Advances the clock: emits segment switches. Call once per second.
  RunSession tick(DateTime now) {
    if (state != RunSessionState.running) return _copy(events: const []);
    return _withEvents(now, _copy(events: const []));
  }

  /// Feeds one position fix. Ignored unless running. Bad fixes (poor
  /// accuracy, out-of-order, implausible jumps, jitter) never change the
  /// distance.
  RunSession addFix(PositionFix fix, DateTime now) {
    if (state != RunSessionState.running) return _copy(events: const []);
    var next = _copy(events: const []);
    switch (_accepts(fix)) {
      case _Verdict.take:
        final prev = (newStretch || route.isEmpty) ? null : route.last;
        next = next._copy(
          route: [...route, fix],
          distanceMeters:
              distanceMeters + (prev == null ? 0 : prev.distanceTo(fix)),
          newStretch: false,
          stretchStart: prev == null ? route.length : stretchStart,
          speedRejects: 0,
        );
      case _Verdict.jump:
        // After a few jumps in a row the old anchor is the outlier: start a
        // new stretch from the next accepted fix.
        final prevJump = lastJump;
        final consistent =
            speedRejects > 0 &&
            prevJump != null &&
            fix.time.difference(prevJump.time) <= maxJumpGap &&
            _plausible(prevJump, fix);
        final rejects = consistent ? speedRejects + 1 : 1;
        final giveUp = rejects >= maxSpeedRejects;
        // The anchor is the outlier: remove it from the route and take its
        // step out of the distance, so the stored route has no stray fix
        // (EIS-94).
        final anchorStep = route.length - 1 > stretchStart
            ? route[route.length - 2].distanceTo(route.last)
            : 0.0;
        next = next._copy(
          route: giveUp && route.isNotEmpty
              ? route.sublist(0, route.length - 1)
              : null,
          distanceMeters: giveUp
              ? math.max(0.0, distanceMeters - anchorStep)
              : null,
          speedRejects: giveUp ? 0 : rejects,
          newStretch: giveUp ? true : newStretch,
          lastJump: fix,
        );
      case _Verdict.drop:
        break;
      case _Verdict.noise:
        // Consistent with the anchor: any earlier spike was a one-off.
        next = next._copy(speedRejects: 0);
    }
    return _withEvents(now, next);
  }

  /// Jumps in a row before the anchor fix is given up.
  static const maxSpeedRejects = 3;

  /// Jumps further apart than this do not form a streak.
  static const maxJumpGap = Duration(seconds: 5);

  bool _plausible(PositionFix a, PositionFix b) {
    final dt = b.time.difference(a.time).inMicroseconds / 1e6;
    return dt > 0 && a.distanceTo(b) / dt <= filter.maxSpeedMetersPerSecond;
  }

  _Verdict _accepts(PositionFix fix) {
    final acc = fix.accuracyMeters;
    if (acc != null && acc > filter.maxAccuracyMeters) return _Verdict.drop;
    // Stale fixes (cached before start or delivered late after a pause).
    if (resumedAt != null && fix.time.isBefore(resumedAt!)) {
      return _Verdict.drop;
    }
    if (route.isEmpty) return _Verdict.take;
    final prev = route.last;
    final dt = fix.time.difference(prev.time).inMicroseconds / 1e6;
    if (dt <= 0) return _Verdict.drop;
    if (newStretch) return _Verdict.take;
    final d = prev.distanceTo(fix);
    if (d / dt > filter.maxSpeedMetersPerSecond) return _Verdict.jump;
    // A fix that clearly belongs to the earlier rejected jumps, not to the
    // anchor, means the anchor is the outlier even if the speed looks fine.
    final prevJump = lastJump;
    if (speedRejects > 0 &&
        prevJump != null &&
        fix.time.difference(prevJump.time) <= maxJumpGap &&
        _plausible(prevJump, fix) &&
        prevJump.distanceTo(fix) < d / 2) {
      return _Verdict.jump;
    }
    // Standing still, GPS wanders by about its own accuracy.
    final noise = ((prev.accuracyMeters ?? 0) + (acc ?? 0)) / 2;
    if (d < math.max(filter.minStepMeters, noise)) return _Verdict.noise;
    return _Verdict.take;
  }

  RunSession _withEvents(DateTime now, RunSession s) {
    final moving = s.movingTimeAt(now);
    final pos = s.plan.positionAt(moving);
    final out = <RunEvent>[];
    var last = s.lastSegmentIndex;
    if (pos != null && pos.segmentIndex != last) {
      out.add(PhaseChanged(segmentIndex: pos.segmentIndex, phase: pos.phase));
      last = pos.segmentIndex;
    }
    if (pos == null &&
        s.plan.isCompleteAt(moving) &&
        s.lastSegmentIndex != _completed) {
      out.add(const PlanCompleted());
      last = _completed;
    }
    if (out.isEmpty) return s;
    return s._copy(lastSegmentIndex: last, events: out);
  }

  static const _completed = -1;

  RunSession _copy({
    RunSessionState? state,
    DateTime? startedAt,
    DateTime? finishedAt,
    DateTime? resumedAt,
    bool clearResumedAt = false,
    Duration? activeBeforeResume,
    List<PositionFix>? route,
    double? distanceMeters,
    int? lastSegmentIndex,
    List<RunEvent>? events,
    bool? newStretch,
    int? stretchStart,
    int? speedRejects,
    PositionFix? lastJump,
  }) => RunSession._(
    state: state ?? this.state,
    plan: plan,
    filter: filter,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt ?? this.finishedAt,
    resumedAt: clearResumedAt ? null : (resumedAt ?? this.resumedAt),
    activeBeforeResume: activeBeforeResume ?? this.activeBeforeResume,
    route: route ?? this.route,
    distanceMeters: distanceMeters ?? this.distanceMeters,
    lastSegmentIndex: lastSegmentIndex ?? this.lastSegmentIndex,
    events: events ?? this.events,
    newStretch: newStretch ?? this.newStretch,
    stretchStart: stretchStart ?? this.stretchStart,
    speedRejects: speedRejects ?? this.speedRejects,
    lastJump: lastJump ?? this.lastJump,
  );
}

enum _Verdict { take, drop, jump, noise }
