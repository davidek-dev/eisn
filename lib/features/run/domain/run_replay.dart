import 'position_fix.dart';
import 'run_profile.dart';

/// Where a runner is on the way.
typedef RunSpot = ({double lat, double lon});

/// A stored run that can be asked where the runner was after any time.
/// Pauses are left out. Contains location data: never log it.
final class RunReplay {
  RunReplay(this.route, {required this.moving, required double meters}) {
    var time = 0.0, way = 0.0;
    for (final (i, p) in route.indexed) {
      if (i > 0) {
        final gap = p.time.difference(route[i - 1].time);
        if (gap <= pauseGap) {
          time += gap.inMilliseconds / 1000;
          way += p.distanceTo(route[i - 1]);
        }
      }
      _times.add(time);
      _ways.add(way);
    }
    // The stored distance and time are the filtered ones; both agree at the
    // end of the run.
    if (way > 0) _stretch = meters / way;
    if (time > 0 && moving.inSeconds > 0) {
      _slow = time / (moving.inMilliseconds / 1000);
    }
  }

  final List<PositionFix> route;
  final Duration moving;
  final List<double> _times = [];
  final List<double> _ways = [];
  double _stretch = 1;
  double _slow = 1;

  /// Metres and place after [time] of moving. The place is null without a
  /// route. After the end the runner stays at the finish.
  ({double meters, RunSpot? spot, int index}) at(Duration time) {
    if (route.isEmpty) return (meters: 0, spot: null, index: 0);
    final t = time.inMilliseconds / 1000 * _slow;
    // The first fix that is later than t.
    var low = 0, high = _times.length - 1;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_times[middle] > t) {
        high = middle;
      } else {
        low = middle + 1;
      }
    }
    final b = low, a = b == 0 ? 0 : b - 1;
    final span = _times[b] - _times[a];
    final part = span <= 0 ? 1.0 : ((t - _times[a]) / span).clamp(0.0, 1.0);
    double between(double x, double y) => x + (y - x) * part;
    return (
      meters: between(_ways[a], _ways[b]) * _stretch,
      spot: (
        lat: between(route[a].latitude, route[b].latitude),
        lon: between(route[a].longitude, route[b].longitude),
      ),
      index: a,
    );
  }
}
