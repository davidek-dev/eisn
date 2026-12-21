import 'dart:async';

import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake source: tests push fixes by hand.
class FakePositionSource implements PositionSource {
  final _controller = StreamController<PositionFix>.broadcast();
  @override
  Stream<PositionFix> get fixes => _controller.stream;
  void push(PositionFix fix) => _controller.add(fix);
}

final t0 = DateTime.utc(2026, 12, 20, 8);

/// A point [meters] north of the origin, [seconds] after t0.
PositionFix at(double meters, int seconds, {double? accuracy = 5}) =>
    PositionFix(
      latitude: 50 + meters / 111195,
      longitude: 8,
      time: t0.add(Duration(seconds: seconds)),
      accuracyMeters: accuracy,
    );

DateTime sec(int s) => t0.add(Duration(seconds: s));

void main() {
  group('PositionFix.distanceTo', () {
    test('one degree of latitude is about 111.2 km', () {
      final a = PositionFix(latitude: 50, longitude: 8, time: _epoch);
      final b = PositionFix(latitude: 51, longitude: 8, time: _epoch);
      expect(a.distanceTo(b), closeTo(111195, 50));
    });

    test('same point is zero', () {
      expect(at(0, 0).distanceTo(at(0, 5)), 0);
    });
  });

  test('IntervalSegment equality and IntervalPlan.isEmpty', () {
    const a = IntervalSegment(RunPhase.run, Duration(seconds: 5));
    const b = IntervalSegment(RunPhase.run, Duration(seconds: 5));
    const c = IntervalSegment(RunPhase.walk, Duration(seconds: 5));
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a == c, isFalse);
    expect(IntervalPlan.none.isEmpty, isTrue);
    expect(IntervalPlan([a]).isEmpty, isFalse);
  });

  group('IntervalPlan', () {
    final plan = IntervalPlan.repeated(
      run: const Duration(minutes: 1),
      walk: const Duration(minutes: 2),
      repeats: 2,
      warmUp: const Duration(minutes: 5),
    );

    test('expands to warm-up plus repeats', () {
      expect(plan.segments.length, 5);
      expect(plan.totalDuration, const Duration(minutes: 11));
    });

    test('positionAt finds the segment and remaining time', () {
      final p = plan.positionAt(const Duration(minutes: 5, seconds: 30))!;
      expect(p.phase, RunPhase.run);
      expect(p.segmentIndex, 1);
      expect(p.remaining, const Duration(seconds: 30));
    });

    test('boundary belongs to the next segment', () {
      expect(plan.positionAt(const Duration(minutes: 5))!.phase, RunPhase.run);
    });

    test('null after the end, complete flag set', () {
      expect(plan.positionAt(const Duration(minutes: 11)), isNull);
      expect(plan.isCompleteAt(const Duration(minutes: 11)), isTrue);
      expect(plan.isCompleteAt(const Duration(minutes: 10)), isFalse);
    });

    test('empty plan never completes', () {
      expect(IntervalPlan.none.isCompleteAt(const Duration(hours: 5)), isFalse);
      expect(IntervalPlan.none.positionAt(Duration.zero), isNull);
    });

    test('no walk part gives only run segments', () {
      final p = IntervalPlan.repeated(
        run: const Duration(minutes: 1),
        walk: Duration.zero,
        repeats: 3,
      );
      expect(p.segments.length, 3);
    });
  });

  group('state machine', () {
    test('idle -> running -> paused -> running -> finished', () {
      var s = RunSession.idle();
      expect(s.state, RunSessionState.idle);
      s = s.start(sec(0));
      expect(s.state, RunSessionState.running);
      s = s.pause(sec(10));
      expect(s.state, RunSessionState.paused);
      s = s.resume(sec(40));
      expect(s.state, RunSessionState.running);
      s = s.finish(sec(60));
      expect(s.state, RunSessionState.finished);
      expect(s.finishedAt, sec(60));
    });

    test('invalid transitions are ignored', () {
      final idle = RunSession.idle();
      expect(idle.pause(sec(1)).state, RunSessionState.idle);
      expect(idle.resume(sec(1)).state, RunSessionState.idle);
      expect(idle.finish(sec(1)).state, RunSessionState.idle);
      final done = idle.start(sec(0)).finish(sec(5));
      expect(done.start(sec(6)).state, RunSessionState.finished);
      expect(done.resume(sec(6)).state, RunSessionState.finished);
    });

    test('moving time excludes pauses', () {
      var s = RunSession.idle().start(sec(0));
      expect(s.movingTimeAt(sec(10)), const Duration(seconds: 10));
      s = s.pause(sec(10));
      expect(s.movingTimeAt(sec(100)), const Duration(seconds: 10));
      s = s.resume(sec(100));
      expect(s.movingTimeAt(sec(120)), const Duration(seconds: 30));
      s = s.finish(sec(130));
      expect(s.movingTimeAt(sec(999)), const Duration(seconds: 40));
    });

    test('finishing while paused keeps moving time', () {
      final s = RunSession.idle().start(sec(0)).pause(sec(20)).finish(sec(200));
      expect(s.movingTimeAt(sec(300)), const Duration(seconds: 20));
    });
  });

  group('distance and pace', () {
    RunSession running() => RunSession.idle().start(sec(0));

    test('accumulates distance over accepted fixes', () {
      var s = running();
      for (var i = 0; i <= 5; i++) {
        s = s.addFix(at(i * 30.0, i * 10), sec(i * 10));
      }
      expect(s.distanceMeters, closeTo(150, 1));
      expect(s.route.length, 6);
    });

    test('average pace in sec/km', () {
      var s = running();
      // 3 m/s -> 333.3 s/km
      for (var i = 0; i <= 10; i++) {
        s = s.addFix(at(i * 30.0, i * 10), sec(i * 10));
      }
      expect(s.averagePaceSecPerKm(sec(100)), closeTo(333.3, 3));
    });

    test('average pace is null before 10 m', () {
      final s = running().addFix(at(0, 1), sec(1));
      expect(s.averagePaceSecPerKm(sec(10)), isNull);
    });

    test('current pace uses the recent window', () {
      var s = running();
      // slow 2 m/s for 60 s, then fast 4 m/s for 40 s
      for (var i = 0; i <= 12; i++) {
        s = s.addFix(at(i * 10.0, i * 5), sec(i * 5));
      }
      for (var i = 1; i <= 8; i++) {
        s = s.addFix(at(120 + i * 20.0, 60 + i * 5), sec(60 + i * 5));
      }
      expect(s.currentPaceSecPerKm(sec(100)), closeTo(250, 15));
    });

    test('current pace is null with too few fixes', () {
      expect(running().currentPaceSecPerKm(sec(100)), isNull);
      expect(
        running().addFix(at(0, 1), sec(1)).currentPaceSecPerKm(sec(100)),
        isNull,
      );
    });

    test('drops inaccurate fixes', () {
      var s = running().addFix(at(0, 0), sec(0));
      s = s.addFix(at(50, 10, accuracy: 60), sec(10));
      expect(s.route.length, 1);
      expect(s.distanceMeters, 0);
    });

    test('accepts fixes without accuracy information', () {
      var s = running().addFix(at(0, 0, accuracy: null), sec(0));
      s = s.addFix(at(30, 10, accuracy: null), sec(10));
      expect(s.distanceMeters, closeTo(30, 1));
    });

    test('drops implausible jumps', () {
      var s = running().addFix(at(0, 0), sec(0));
      s = s.addFix(at(500, 5), sec(5)); // 100 m/s
      expect(s.route.length, 1);
      s = s.addFix(at(15, 6), sec(6));
      expect(s.distanceMeters, closeTo(15, 1));
    });

    test('drops out-of-order and duplicate-time fixes', () {
      var s = running().addFix(at(0, 10), sec(10));
      s = s.addFix(at(20, 10), sec(10));
      s = s.addFix(at(20, 5), sec(10));
      expect(s.route.length, 1);
    });

    test('jitter is ignored but slow movement still adds up', () {
      var s = running().addFix(at(0, 0, accuracy: 1), sec(0));
      s = s.addFix(at(1, 5, accuracy: 1), sec(5));
      s = s.addFix(at(2, 10, accuracy: 1), sec(10));
      expect(s.distanceMeters, 0);
      s = s.addFix(at(4, 15, accuracy: 1), sec(15));
      expect(s.distanceMeters, closeTo(4, 0.5));
    });

    test('fixes while paused or idle change nothing', () {
      final idle = RunSession.idle().addFix(at(0, 0), sec(0));
      expect(idle.route, isEmpty);
      var s = running().addFix(at(0, 0), sec(0)).pause(sec(5));
      s = s.addFix(at(100, 6), sec(6));
      expect(s.route.length, 1);
    });

    test('the walk during a pause is not counted as distance', () {
      var s = running().addFix(at(0, 0), sec(0));
      s = s.addFix(at(30, 10), sec(10)).pause(sec(10));
      s = s.resume(sec(300));
      // 400 m walked while paused: the first fix after resume adds nothing
      s = s.addFix(at(430, 310), sec(310));
      expect(s.distanceMeters, closeTo(30, 1));
      s = s.addFix(at(460, 320), sec(320));
      expect(s.distanceMeters, closeTo(60, 1));
    });

    test('current pace ignores the time before a pause', () {
      var s = running();
      for (var i = 0; i <= 4; i++) {
        s = s.addFix(at(i * 30.0, i * 5), sec(i * 5));
      }
      s = s.pause(sec(20)).resume(sec(25));
      s = s.addFix(at(300, 26), sec(26));
      expect(s.currentPaceSecPerKm(sec(27)), isNull);
      s = s.addFix(at(330, 36), sec(36));
      expect(s.currentPaceSecPerKm(sec(36)), closeTo(333, 5));
    });

    test('current pace is null when standing still', () {
      var s = running();
      for (var i = 0; i <= 4; i++) {
        s = s.addFix(at(i * 30.0, i * 10), sec(i * 10));
      }
      expect(s.currentPaceSecPerKm(sec(40)), isNotNull);
      expect(s.currentPaceSecPerKm(sec(80)), isNull);
    });

    test('a bad first fix does not block real fixes for good', () {
      var s = running().addFix(at(300, 0, accuracy: 20), sec(0));
      for (var i = 1; i <= 3; i++) {
        s = s.addFix(at(i * 10.0, i * 5), sec(i * 5));
      }
      expect(s.distanceMeters, 0); // 3 jumps rejected, anchor dropped
      expect(s.route, isEmpty); // and removed from the route (EIS-94)
      s = s.addFix(at(40, 20), sec(20));
      s = s.addFix(at(70, 30), sec(30));
      expect(s.distanceMeters, closeTo(30, 1));
    });

    test('a cached fix from inside the pause is ignored after resume', () {
      var s = running().addFix(at(0, 0), sec(0));
      s = s.addFix(at(30, 10), sec(10)).pause(sec(10));
      s = s.resume(sec(240));
      s = s.addFix(at(105, 70), sec(70)); // stamped during the pause
      expect(s.route.length, 2);
      s = s.addFix(at(330, 245), sec(245));
      s = s.addFix(at(360, 255), sec(255));
      expect(s.distanceMeters, closeTo(60, 1));
    });

    test('a dropped anchor leaves the route and its step the distance', () {
      var s = running().addFix(at(0, 0), sec(0));
      s = s.addFix(at(10, 5), sec(5));
      s = s.addFix(at(20, 10), sec(10));
      // 50 m in 5 s is 10 m/s, below the speed limit: accepted as a good
      // fix although it is an outlier.
      s = s.addFix(at(70, 15), sec(15));
      expect(s.route.length, 4);
      expect(s.distanceMeters, closeTo(70, 1));
      // The real track continues; three jumps in a row give the anchor up.
      s = s.addFix(at(25, 16), sec(16));
      s = s.addFix(at(27, 17), sec(17));
      s = s.addFix(at(29, 18), sec(18));
      expect(s.route.map((f) => f.time), [sec(0), sec(5), sec(10)]);
      expect(s.distanceMeters, closeTo(20, 1));
      s = s.addFix(at(40, 19), sec(19));
      s = s.addFix(at(50, 20), sec(20));
      expect(s.route.length, 5); // the new stretch starts at the 40 m fix
      expect(s.distanceMeters, closeTo(30, 1));
    });

    test('a bad anchor is dropped even with sparse fixes', () {
      var s = running().addFix(at(150, 0, accuracy: 20), sec(0));
      s = s.addFix(at(10, 5), sec(5));
      s = s.addFix(at(20, 10), sec(10));
      s = s.addFix(at(30, 15), sec(15));
      expect(s.distanceMeters, 0);
      s = s.addFix(at(40, 20), sec(20));
      s = s.addFix(at(70, 30), sec(30));
      expect(s.distanceMeters, closeTo(30, 1));
    });

    test('one spike followed by noise and real fixes loses nothing', () {
      var s = running().addFix(at(0, 0, accuracy: 10), sec(0));
      s = s.addFix(at(30, 1, accuracy: 10), sec(1)); // spike
      s = s.addFix(at(3, 2, accuracy: 10), sec(2)); // noise floor
      s = s.addFix(at(6, 3, accuracy: 10), sec(3)); // noise floor
      s = s.addFix(at(9, 4, accuracy: 10), sec(4)); // noise floor
      expect(s.route.length, 1);
      s = s.addFix(at(12, 5, accuracy: 10), sec(5));
      s = s.addFix(at(24, 9, accuracy: 10), sec(9));
      s = s.addFix(at(36, 13, accuracy: 10), sec(13));
      expect(s.distanceMeters, closeTo(36, 1));
      expect(s.currentPaceSecPerKm(sec(13)), isNotNull);
    });

    test('ignored calls clear the events of the previous call', () {
      final plan = IntervalPlan.repeated(
        run: const Duration(seconds: 10),
        walk: const Duration(seconds: 10),
        repeats: 1,
      );
      var s = RunSession.idle(plan: plan).start(sec(0));
      expect(s.events, isNotEmpty);
      expect(s.start(sec(1)).events, isEmpty);
      expect(s.resume(sec(1)).events, isEmpty);
      expect(RunSession.idle(plan: plan).tick(sec(1)).events, isEmpty);
      s = s.finish(sec(5));
      expect(s.addFix(at(0, 6), sec(6)).events, isEmpty);
    });

    test('GPS wander within the reported accuracy is not distance', () {
      var s = running().addFix(at(0, 0, accuracy: 15), sec(0));
      for (var i = 1; i <= 20; i++) {
        s = s.addFix(at(i.isEven ? 6 : 0, i, accuracy: 15), sec(i));
      }
      expect(s.distanceMeters, 0);
    });
  });

  group('intervals in a session', () {
    final plan = IntervalPlan.repeated(
      run: const Duration(seconds: 60),
      walk: const Duration(seconds: 90),
      repeats: 2,
    );

    test('start emits the first phase', () {
      final s = RunSession.idle(plan: plan).start(sec(0));
      final e = s.events.single as PhaseChanged;
      expect(e.phase, RunPhase.run);
      expect(e.segmentIndex, 0);
    });

    test('a late fix never brings an earlier block back', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.tick(sec(61));
      expect((s.events.single as PhaseChanged).phase, RunPhase.walk);
      // A fix stamped before the boundary arrives after it.
      s = s.addFix(at(0, 59), sec(59));
      expect(s.events, isEmpty);
      s = s.tick(sec(62));
      expect(s.events, isEmpty);
    });

    test('a late fix after the plan ended repeats nothing', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.tick(sec(300));
      s = s.tick(sec(301));
      s = s.addFix(at(0, 290), sec(290));
      expect(s.events, isEmpty);
      s = s.tick(sec(302));
      expect(s.events, isEmpty);
    });

    test('tick emits each switch exactly once', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.tick(sec(30));
      expect(s.events, isEmpty);
      s = s.tick(sec(60));
      expect((s.events.single as PhaseChanged).phase, RunPhase.walk);
      s = s.tick(sec(61));
      expect(s.events, isEmpty);
      s = s.tick(sec(150));
      expect((s.events.single as PhaseChanged).phase, RunPhase.run);
    });

    test('a late tick still reports the current segment', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.tick(sec(200)); // inside the second walk? 60+90+60=210 -> run
      expect((s.events.single as PhaseChanged).segmentIndex, 2);
    });

    test('plan completion fires once', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.tick(sec(300));
      expect(s.events.single, isA<PlanCompleted>());
      s = s.tick(sec(301));
      expect(s.events, isEmpty);
      expect(s.state, RunSessionState.running);
    });

    test('pause stops the interval clock', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.pause(sec(50));
      s = s.resume(sec(500));
      s = s.tick(sec(505));
      expect(s.events, isEmpty);
      expect(s.intervalAt(sec(505))!.phase, RunPhase.run);
      s = s.tick(sec(510));
      expect((s.events.single as PhaseChanged).phase, RunPhase.walk);
    });

    test('a switch can also be detected from a fix', () {
      var s = RunSession.idle(plan: plan).start(sec(0));
      s = s.addFix(at(0, 61), sec(61));
      expect((s.events.single as PhaseChanged).phase, RunPhase.walk);
    });

    test('no plan means no events', () {
      var s = RunSession.idle().start(sec(0));
      expect(s.events, isEmpty);
      s = s.tick(sec(9999));
      expect(s.events, isEmpty);
      expect(s.intervalAt(sec(10)), isNull);
    });
  });

  test('fake position source delivers fixes to a session', () async {
    final source = FakePositionSource();
    var s = RunSession.idle().start(sec(0));
    final sub = source.fixes.listen((f) => s = s.addFix(f, f.time));
    source.push(at(0, 0));
    source.push(at(30, 10));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(s.distanceMeters, closeTo(30, 1));
  });
}

final _epoch = DateTime.utc(2026);
