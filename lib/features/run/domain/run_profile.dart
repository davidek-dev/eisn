import 'position_fix.dart';
import 'run_interval_plan.dart';

/// A run cut into slices of equal moving time, for the picture of its pace
/// and for replaying it. Contains location data: never log it.
final class RunSlice {
  const RunSlice({
    required this.moving,
    required this.meters,
    required this.sliceMeters,
    required this.sliceSeconds,
    required this.phase,
    required this.position,
  });

  /// Moving time at the end of the slice.
  final Duration moving;

  /// Distance from the start to the end of the slice.
  final double meters;

  final double sliceMeters;
  final double sliceSeconds;

  /// Running or walking by the plan, null for a free run.
  final RunPhase? phase;

  /// Where the slice ends, null before the first fix.
  final PositionFix? position;

  /// Seconds per kilometre, null while (almost) standing.
  double? get paceSecPerKm =>
      sliceMeters < 1 ? null : sliceSeconds / sliceMeters * 1000;
}

/// Longest silence between two fixes that still counts as moving. A longer
/// one is a pause: the session starts a new stretch after it.
const pauseGap = Duration(seconds: 12);

/// Cuts [route] into at most [count] slices. The distance is scaled to
/// [meters], the filtered distance of the run, so both agree.
List<RunSlice> runSlices(
  List<PositionFix> route, {
  required Duration moving,
  required double meters,
  IntervalPlan? plan,
  int count = 34,
}) {
  if (route.length < 2 || moving.inSeconds < count) return const [];
  final times = <double>[0];
  final ways = <double>[0];
  for (var i = 1; i < route.length; i++) {
    final gap = route[i].time.difference(route[i - 1].time);
    final paused = gap > pauseGap;
    times.add(times.last + (paused ? 0 : gap.inMilliseconds / 1000));
    ways.add(ways.last + (paused ? 0 : route[i].distanceTo(route[i - 1])));
  }
  final seconds = times.last;
  if (seconds <= 0 || ways.last <= 0) return const [];
  final scale = meters / ways.last;
  // The first fix comes a little after the start.
  final lead = (moving.inMilliseconds / 1000 - seconds).clamp(
    0.0,
    double.infinity,
  );

  var at = 0;
  double wayAt(double second) {
    while (at < times.length - 2 && times[at + 1] < second) {
      at++;
    }
    final span = times[at + 1] - times[at];
    final part = span <= 0 ? 1.0 : ((second - times[at]) / span).clamp(0.0, 1.0);
    return ways[at] + (ways[at + 1] - ways[at]) * part;
  }

  final step = seconds / count;
  var before = 0.0;
  return List.unmodifiable([
    for (var i = 0; i < count; i++)
      () {
        final way = wayAt((i + 1) * step) * scale;
        final slice = RunSlice(
          moving: Duration(milliseconds: (((i + 1) * step + lead) * 1000).round()),
          meters: way,
          sliceMeters: way - before,
          sliceSeconds: step,
          phase: plan
              ?.positionAt(
                Duration(milliseconds: (((i + 0.5) * step + lead) * 1000).round()),
              )
              ?.phase,
          position: route[at + 1],
        );
        before = way;
        return slice;
      }(),
  ]);
}

/// Average pace over the running parts of [slices], null for a run without
/// a plan.
double? runningPace(List<RunSlice> slices) {
  var meters = 0.0;
  var seconds = 0.0;
  for (final s in slices.where((s) => s.phase == RunPhase.run)) {
    meters += s.sliceMeters;
    seconds += s.sliceSeconds;
  }
  return meters < 10 ? null : seconds / meters * 1000;
}
