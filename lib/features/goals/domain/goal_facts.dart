import 'dart:math' as math;

import '../../plan/domain/plan_date.dart';
import '../../run/domain/position_fix.dart';
import '../../run/domain/run_interval_plan.dart';
import '../../run/domain/run_profile.dart';
import 'goal.dart';

/// What a stored run says about the goals, worked out once from its route.
/// Contains location data ([outline]): never log it.
final class RunFacts {
  const RunFacts({
    required this.startedAt,
    required this.meters,
    required this.moving,
    this.nonStop = Duration.zero,
    this.intervalSpread,
    this.outline = const [],
    this.dark = false,
    this.beforeSunrise = false,
    this.fasterAtTheEnd = false,
  });

  /// Works the facts out from a [route].
  factory RunFacts.from({
    required DateTime startedAt,
    required double meters,
    required Duration moving,
    required IntervalPlan plan,
    required List<PositionFix> route,
  }) {
    final slices = runSlices(route, moving: moving, meters: meters);
    final half = slices.length ~/ 2;
    double pace(Iterable<RunSlice> part) {
      final way = part.fold(0.0, (s, e) => s + e.sliceMeters);
      final time = part.fold(0.0, (s, e) => s + e.sliceSeconds);
      return way < 1 ? double.infinity : time / way * 1000;
    }

    final first = route.firstOrNull;
    final sun = first == null
        ? null
        : sunHeight(first.latitude, first.longitude, startedAt);
    return RunFacts(
      startedAt: startedAt,
      meters: meters,
      moving: moving,
      nonStop: _nonStop(plan, moving, meters),
      intervalSpread: _spread(plan, moving, meters, route),
      outline: [
        if (slices.isNotEmpty)
          for (var i = 0; i < _outlinePoints; i++)
            ?slices[i * (slices.length - 1) ~/ (_outlinePoints - 1)].position,
      ],
      dark: sun != null && sun < -4,
      beforeSunrise:
          sun != null && sun < -0.8 && startedAt.toLocal().hour < 12,
      fasterAtTheEnd:
          meters >= 2000 &&
          plan.isEmpty &&
          half > 0 &&
          pace(slices.skip(half)) < pace(slices.take(half)) * 0.98,
    );
  }

  static const _outlinePoints = 12;

  /// Slower than this counts as walking, so a free run at that pace says
  /// nothing about running without a break.
  static const _walkingPace = 540.0;

  final DateTime startedAt;
  final double meters;
  final Duration moving;

  /// Longest stretch of running without a walking break.
  final Duration nonStop;

  /// Seconds per kilometre between the fastest and slowest running
  /// interval, null with fewer than five.
  final double? intervalSpread;

  /// Twelve points along the way, to recognise the same loop.
  final List<PositionFix> outline;
  final bool dark;
  final bool beforeSunrise;
  final bool fasterAtTheEnd;

  /// Whether [other] took the same way: about the same length, and the
  /// points along it are close, in either direction.
  bool sameWay(RunFacts other) {
    final a = outline, b = other.outline;
    if (a.length < _outlinePoints || b.length < _outlinePoints) return false;
    if ((meters - other.meters).abs() > 0.15 * math.max(meters, other.meters)) {
      return false;
    }
    double apart(List<PositionFix> c) {
      var sum = 0.0;
      for (var i = 0; i < a.length; i++) {
        sum += a[i].distanceTo(c[i]);
      }
      return sum / a.length;
    }

    return math.min(apart(b), apart(b.reversed.toList())) < 150;
  }

  static Duration _nonStop(IntervalPlan plan, Duration moving, double meters) {
    if (plan.isEmpty) {
      final pace = meters < 100
          ? double.infinity
          : moving.inSeconds / meters * 1000;
      return pace < _walkingPace ? moving : Duration.zero;
    }
    var start = Duration.zero;
    var best = Duration.zero;
    for (final s in plan.segments) {
      final end = start + s.duration;
      final run = (moving < end ? moving : end) - start;
      if (s.phase == RunPhase.run && run > best) best = run;
      start = end;
      if (start >= moving) break;
    }
    return best;
  }

  static double? _spread(
    IntervalPlan plan,
    Duration moving,
    double meters,
    List<PositionFix> route,
  ) {
    final runs = plan.segments.where((s) => s.phase == RunPhase.run).length;
    if (runs < 5 || moving < plan.totalDuration) return null;
    // One slice per five seconds is fine enough for a one minute interval.
    final slices = runSlices(
      route,
      moving: moving,
      meters: meters,
      count: math.max(34, moving.inSeconds ~/ 5),
    );
    if (slices.isEmpty) return null;
    final paces = <double>[];
    var start = Duration.zero;
    for (final s in plan.segments) {
      final end = start + s.duration;
      if (s.phase == RunPhase.run) {
        final part = slices.where((e) => e.moving > start && e.moving <= end);
        final way = part.fold(0.0, (m, e) => m + e.sliceMeters);
        final time = part.fold(0.0, (t, e) => t + e.sliceSeconds);
        if (way < 20) return null;
        paces.add(time / way * 1000);
      }
      start = end;
    }
    return paces.reduce(math.max) - paces.reduce(math.min);
  }
}

/// Height of the sun above the horizon in degrees, good to about half a
/// degree (NOAA's low precision formulas).
double sunHeight(double latitude, double longitude, DateTime time) {
  final days =
      time.toUtc().difference(DateTime.utc(2000, 1, 1, 12)).inSeconds / 86400;
  double rad(double degrees) => degrees * math.pi / 180;
  final mean = rad((357.529 + 0.98560028 * days) % 360);
  final lon = rad(
    (280.459 +
            0.98564736 * days +
            1.915 * math.sin(mean) +
            0.020 * math.sin(2 * mean)) %
        360,
  );
  final tilt = rad(23.439 - 0.00000036 * days);
  final declination = math.asin(math.sin(tilt) * math.sin(lon));
  final ascension = math.atan2(math.cos(tilt) * math.sin(lon), math.cos(lon));
  final sidereal = rad((280.46062 + 360.98564737 * days + longitude) % 360);
  final hour = sidereal - ascension;
  final height = math.asin(
    math.sin(rad(latitude)) * math.sin(declination) +
        math.cos(rad(latitude)) * math.cos(declination) * math.cos(hour),
  );
  return height * 180 / math.pi;
}

/// Everything the goals are measured by.
final class GoalFacts {
  const GoalFacts({
    this.runs = const [],
    this.trainingDays = const {},
    this.fullRoutines = 0,
    this.restedDays = const {},
    this.stoppedForPain = false,
    this.fullWeek = false,
  });

  /// Oldest first.
  final List<RunFacts> runs;

  /// Days with a run or another training.
  final Set<PlanDate> trainingDays;

  /// Days on which the whole routine was done.
  final int fullRoutines;

  /// Days the owner woke up rested, 4 or 5 of 5.
  final Set<PlanDate> restedDays;

  /// A run was logged with pain that means stop.
  final bool stoppedForPain;

  /// All planned runs of one week were done.
  final bool fullWeek;
}

/// How far every goal is.
List<GoalProgress> goalProgress(GoalFacts facts) {
  final runs = facts.runs.where((r) => r.meters >= 100).toList();
  double yes(bool value) => value ? 1 : 0;

  // Ways that were taken, each with how often.
  final ways = <(RunFacts, int)>[];
  for (final run in runs.where((r) => r.outline.isNotEmpty)) {
    final i = ways.indexWhere((w) => w.$1.sameWay(run));
    if (i < 0) {
      ways.add((run, 1));
    } else {
      ways[i] = (ways[i].$1, ways[i].$2 + 1);
    }
  }
  final weeks = {
    for (final day in facts.trainingDays) day.addDays(1 - day.weekday),
  };
  final spreads = [for (final r in runs) ?r.intervalSpread];
  var back = false;
  for (var i = 1; i < runs.length; i++) {
    if (runs[i].startedAt.difference(runs[i - 1].startedAt).inDays >= 10) {
      back = true;
    }
  }
  final meters = runs.fold(0.0, (s, r) => s + r.meters);

  return [
    for (final goal in Goal.values)
      GoalProgress(goal, switch (goal) {
        Goal.distance =>
          runs.fold(0.0, (m, r) => math.max(m, r.meters)) / 1000,
        Goal.runs => runs.length.toDouble(),
        Goal.weeks => weeks.length.toDouble(),
        Goal.nonStop =>
          runs.fold(0, (m, r) => math.max(m, r.nonStop.inSeconds)) / 60,
        Goal.places => meters / 1000,
        Goal.newWays => ways.length.toDouble(),
        Goal.sameLoop => ways.fold(0, (m, w) => math.max(m, w.$2)).toDouble(),
        Goal.afterDark => runs.where((r) => r.dark).length.toDouble(),
        Goal.beforeSunrise =>
          runs.where((r) => r.beforeSunrise).length.toDouble(),
        Goal.routine => facts.fullRoutines.toDouble(),
        Goal.hours =>
          runs.fold(0, (s, r) => s + r.moving.inSeconds) / 3600,
        Goal.likeAClock => spreads.isEmpty ? null : spreads.reduce(math.min),
        Goal.wellRested =>
          runs
              .where(
                (r) =>
                    facts.restedDays.contains(PlanDate.fromLocal(r.startedAt)),
              )
              .length
              .toDouble(),
        Goal.firstRun => yes(runs.isNotEmpty),
        Goal.goodCall => yes(facts.stoppedForPain),
        Goal.fullWeek => yes(facts.fullWeek),
        Goal.comeback => yes(back),
        Goal.newYear => yes(
          runs.any((r) {
            final day = r.startedAt.toLocal();
            return day.month == 1 && day.day == 1;
          }),
        ),
        Goal.fasterAtTheEnd => yes(runs.any((r) => r.fasterAtTheEnd)),
      }),
  ];
}

/// The ladder closest to its next step, for "next" on top of the goals.
GoalProgress? nextGoal(List<GoalProgress> all) {
  GoalProgress? best;
  for (final p in all) {
    if (!p.goal.isLadder || p.next == null || p.goal.smallerIsBetter) continue;
    if (best == null || p.share > best.share) best = p;
  }
  return best;
}
