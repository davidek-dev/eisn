import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_replay.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 1, 9);
  // Invented: about 11.1 m north every 4 s, with a pause of a minute.
  final route = [
    for (var i = 0; i <= 100; i++)
      PositionFix(
        latitude: 10 + i * 0.0001,
        longitude: 20,
        time: start.add(Duration(seconds: i * 4 + (i > 50 ? 60 : 0))),
      ),
  ];

  // The step over the pause adds neither time nor distance.
  final replay = RunReplay(
    route,
    moving: const Duration(seconds: 396),
    meters: 1100,
  );

  test('starts at zero and ends with the stored distance', () {
    expect(replay.at(Duration.zero).meters, 0);
    expect(
      replay.at(const Duration(seconds: 396)).meters,
      closeTo(1100, 0.5),
    );
    expect(replay.at(const Duration(hours: 1)).meters, closeTo(1100, 0.5));
    expect(replay.at(const Duration(hours: 1)).spot!.lat, closeTo(10.01, 1e-9));
  });

  test('a pause does not count', () {
    final half = replay.at(const Duration(seconds: 198));
    expect(half.meters, closeTo(550, 6));
    expect(half.spot!.lat, closeTo(10.005, 0.0002));
  });

  test('goes only forward', () {
    var last = -1.0;
    for (var s = 0; s <= 400; s += 3) {
      final meters = replay.at(Duration(seconds: s)).meters;
      expect(meters, greaterThanOrEqualTo(last));
      last = meters;
    }
  });

  test('without a route there is no place', () {
    final empty = RunReplay(
      const [],
      moving: const Duration(minutes: 5),
      meters: 500,
    );
    expect(empty.at(const Duration(minutes: 1)).spot, isNull);
  });
}
