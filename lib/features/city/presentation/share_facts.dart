import 'dart:math' as math;

import '../../run/data/run_repository.dart';
import '../../run/domain/run_format.dart';
import '../../run/domain/run_interval_plan.dart';
import '../../run/domain/run_profile.dart';
import '../domain/clay_card.dart';

/// What a shared picture says about a run.
final class ShareFacts {
  const ShareFacts({
    required this.km,
    required this.time,
    required this.pace,
    required this.spokes,
  });

  factory ShareFacts.of(RunSummary run, List<RunSlice> slices) => ShareFacts(
    km: formatRunDistanceKm(run.distanceMeters),
    time: formatRunClock(run.movingTime),
    pace: formatRunPace(run.paceSecPerKm),
    spokes: run.intervals.isEmpty
        ? _byPace(slices)
        : _byPlan(run.intervals, run.movingTime),
  );

  final String km;
  final String time;
  final String pace;
  final List<ShareSpoke> spokes;

  /// One spoke per minute, for long runs one per several minutes.
  static List<ShareSpoke> _byPlan(IntervalPlan plan, Duration moving) {
    final seconds = math.min(moving.inSeconds, plan.totalDuration.inSeconds);
    final count = math.min(48, math.max(1, (seconds / 60).round()));
    final phases = [
      for (var i = 0; i < count; i++)
        plan
            .positionAt(Duration(seconds: ((i + 0.5) * seconds / count).round()))
            ?.phase,
    ];
    final first = phases.indexOf(RunPhase.run);
    final last = phases.lastIndexOf(RunPhase.run);
    return [
      for (final (i, phase) in phases.indexed)
        if (phase == RunPhase.run)
          const ShareSpoke.run(5)
        else if (i > first && i < last)
          const ShareSpoke.walk()
        else
          const ShareSpoke.quiet(),
    ];
  }

  /// Without a plan the length of a spoke is the pace: longer is faster.
  static List<ShareSpoke> _byPace(List<RunSlice> slices) {
    final known = [
      for (final s in slices)
        if (s.paceSecPerKm case final p? when p < 1500) p,
    ];
    if (known.isEmpty) return const [];
    final fast = known.reduce(math.min);
    final slow = math.max(known.reduce(math.max), fast + 30);
    return [
      for (final s in slices)
        if (s.paceSecPerKm case final p? when p < 1500)
          ShareSpoke.run(2 + ((slow - p) / (slow - fast) * 3).round())
        else
          const ShareSpoke.quiet(),
    ];
  }
}
