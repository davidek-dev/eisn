import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/run/data/geolocator_position_source.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/data/run_tracker.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import '../fakes.dart';

void main() {
  // Synthetic start; fixes move 4.4 m north per second (4.4 m/s is a fast jog).
  final t0 = DateTime.utc(2026, 12, 20, 8);
  late AppDatabase db;
  late RunRepository repo;
  late FakePositionSource source;
  late DateTime wall;

  PositionFix fixAt(int second, {DateTime? time}) => PositionFix(
    latitude: 10 + second * 0.00004,
    longitude: 20,
    time: time ?? t0.add(Duration(seconds: second)),
    accuracyMeters: 2,
  );

  RunTracker tracker() => RunTracker(
    source: source,
    repository: repo,
    clock: () => wall,
    tickEvery: const Duration(hours: 1),
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = RunRepository(db);
    source = FakePositionSource();
    wall = t0;
  });

  tearDown(() => db.close());

  test('does not listen before start, listens while running', () async {
    final t = tracker();
    expect(source.listening, isFalse);

    t.start();
    expect(source.listening, isTrue);
    expect(t.session.state, RunSessionState.running);

    await t.dispose();
  });

  test('fixes become distance and route', () async {
    final t = tracker()..start();

    for (var i = 1; i <= 20; i++) {
      wall = t0.add(Duration(seconds: i));
      source.emit(fixAt(i));
    }

    expect(t.session.route, hasLength(20));
    expect(t.session.distanceMeters, greaterThan(50));
    await t.dispose();
  });

  test('a fix far from the clock is dropped (one clock for both)', () async {
    final t = tracker()..start();
    wall = t0.add(const Duration(seconds: 100));

    // A cached fix from five minutes ago and one from the future.
    source.emit(fixAt(1, time: wall.subtract(const Duration(minutes: 5))));
    source.emit(fixAt(2, time: wall.add(const Duration(minutes: 5))));
    source.emit(fixAt(3, time: wall));

    expect(t.session.route, hasLength(1));
    await t.dispose();
  });

  test('a fix is fed with its own timestamp as now', () async {
    final t = tracker()..start();
    wall = t0.add(const Duration(seconds: 10));
    for (var i = 5; i <= 10; i++) {
      source.emit(fixAt(i));
    }

    // Pace is available only when now is close to the fix times.
    expect(t.session.currentPaceSecPerKm(t.session.route.last.time), isNotNull);
    await t.dispose();
  });

  test('finish stops the service and stores the run with its route', () async {
    final t = tracker()..start();
    for (var i = 1; i <= 15; i++) {
      wall = t0.add(Duration(seconds: i));
      source.emit(fixAt(i));
    }

    final id = await t.finish();

    expect(source.listening, isFalse);
    expect(t.session.state, RunSessionState.finished);
    final run = (await repo.run(id!))!;
    expect(run.movingTime, const Duration(seconds: 15));
    expect(await repo.route(id), hasLength(15));
    await t.dispose();
  });

  test('pause keeps the time and resume continues', () async {
    final t = tracker()..start();
    wall = t0.add(const Duration(seconds: 10));
    t.pause();
    wall = t0.add(const Duration(seconds: 70));
    t.resume();
    wall = t0.add(const Duration(seconds: 80));

    final id = await t.finish();

    expect((await repo.run(id!))!.movingTime, const Duration(seconds: 20));
    await t.dispose();
  });

  test('finish without a running session stores nothing', () async {
    final t = tracker();

    expect(await t.finish(), isNull);
    expect(await repo.runs(), isEmpty);
    await t.dispose();
  });

  test('a stream error is reported and the run goes on', () async {
    final t = tracker()..start();

    source.fail(StateError('location switched off'));
    expect(t.error, isA<StateError>());

    wall = t0.add(const Duration(seconds: 1));
    source.emit(fixAt(1));
    expect(t.error, isNull);
    expect(t.session.route, hasLength(1));
    await t.dispose();
  });

  test('dispose without finish stores nothing and stops the service', () async {
    final t = tracker()..start();
    source.emit(fixAt(0));

    await t.dispose();

    expect(source.listening, isFalse);
    expect(await repo.runs(), isEmpty);
  });

  test('fixFromPosition keeps the platform timestamp', () {
    final position = Position(
      latitude: 10,
      longitude: 20,
      timestamp: t0,
      accuracy: 4.5,
      altitude: 100,
      altitudeAccuracy: 1,
      heading: 0,
      headingAccuracy: 0,
      speed: 3,
      speedAccuracy: 0,
    );

    final fix = fixFromPosition(position);

    expect(fix.time, t0);
    expect(fix.accuracyMeters, 4.5);
    expect(fix.altitudeMeters, 100);
  });

  test('unknown accuracy (0) becomes null, not a perfect fix', () {
    final position = Position(
      latitude: 10,
      longitude: 20,
      timestamp: t0,
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

    expect(fixFromPosition(position).accuracyMeters, isNull);
  });
}
