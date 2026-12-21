/// Text forms of the numbers on the live run screen. Pure Dart, no locale:
/// run numbers use a colon for time and a point for decimals, like a
/// running watch.
library;

/// Placeholder for a value that is not known yet (no pace before the first
/// metres).
const String runNoValue = '--:--';

/// A duration as `m:ss`, or `h:mm:ss` from one hour on. Negative durations
/// count as zero.
String formatRunClock(Duration duration) {
  final total = duration.isNegative ? 0 : duration.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}

/// A time left in a block, rounded up to whole seconds so the display
/// shows `0:01` until the block really ends and never `0:00` early.
String formatRunRemaining(Duration remaining) {
  final micros = remaining.inMicroseconds;
  if (micros <= 0) return formatRunClock(Duration.zero);
  return formatRunClock(Duration(seconds: (micros + 999999) ~/ 1000000));
}

/// A pace in seconds per kilometre as `m:ss`. [runNoValue] when [secPerKm]
/// is null or slower than 60 min/km, which only happens when standing
/// still.
String formatRunPace(double? secPerKm) {
  if (secPerKm == null || !secPerKm.isFinite || secPerKm >= 3600) {
    return runNoValue;
  }
  final total = secPerKm.round();
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

/// A distance in metres as kilometres with two decimals, `3.42`.
String formatRunDistanceKm(double meters) =>
    (meters <= 0 ? 0.0 : meters / 1000).toStringAsFixed(2);
