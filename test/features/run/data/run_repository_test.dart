import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';

// Made-up coordinates on a synthetic line; no real location data in tests.
final _t0 = DateTime.utc(2026, 12, 20, 8);

PositionFix _fix(int second, {double? accuracy = 2, double? altitude}) =>
    PositionFix(
      latitude: 10 + second * 0.00004,
      longitude: 20,
      time: _t0.add(Duration(seconds: second)),
      accuracyMeters: accuracy,
      altitudeMeters: altitude,
    );

RunSession _finishedRun({int fixes = 30}) {
  var s = RunSession.idle().start(_t0);
  for (var i = 1; i <= fixes; i++) {
    final fix = _fix(i, altitude: 100.0 + i);
    s = s.addFix(fix, fix.time);
  }
  return s.finish(_t0.add(Duration(seconds: fixes)));
}

void main() {
  late AppDatabase db;
  late RunRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = RunRepository(db);
  });

  tearDown(() => db.close());

  test('saves a finished run with its full route in order', () async {
    final session = _finishedRun();
    expect(session.route.length, greaterThan(20));

    final id = await repo.saveFinished(session);

    final run = (await repo.run(id))!;
    expect(run.hasRoute, isTrue);
    expect(run.startedAt, session.startedAt);
    expect(run.movingTime, const Duration(seconds: 30));
    expect(run.distanceMeters, closeTo(session.distanceMeters, 1e-9));
    final route = await repo.route(id);
    expect(route.length, session.route.length);
    for (var i = 0; i < route.length; i++) {
      expect(route[i].latitude, session.route[i].latitude);
      expect(route[i].longitude, session.route[i].longitude);
      expect(route[i].time, session.route[i].time);
      expect(route[i].accuracyMeters, 2);
      expect(route[i].altitudeMeters, session.route[i].altitudeMeters);
    }
  });

  test('keeps millisecond precision of the fix time', () async {
    var s = RunSession.idle().start(_t0);
    final fix = PositionFix(
      latitude: 10,
      longitude: 20,
      time: _t0.add(const Duration(milliseconds: 1234)),
      accuracyMeters: 2,
    );
    s = s.addFix(fix, fix.time).finish(_t0.add(const Duration(seconds: 2)));

    final id = await repo.saveFinished(s);

    expect((await repo.route(id)).single.time, fix.time);
  });

  test('links the run to a planned session', () async {
    final sessionId = await db
        .into(db.trainingSessions)
        .insert(
          TrainingSessionsCompanion.insert(
            scheduledAt: _t0,
            kind: 'run',
            title: 'main run',
          ),
        );

    final id = await repo.saveFinished(
      _finishedRun(),
      trainingSessionId: sessionId,
    );

    expect((await repo.run(id))!.trainingSessionId, sessionId);
  });

  test('refuses a run that is not finished', () async {
    final running = RunSession.idle().start(_t0);

    expect(() => repo.saveFinished(running), throwsStateError);
    expect(await repo.runs(), isEmpty);
  });

  test('lists runs newest first', () async {
    final a = await repo.saveFinished(_finishedRun());
    var s = RunSession.idle().start(_t0.add(const Duration(days: 1)));
    s = s.finish(_t0.add(const Duration(days: 1, minutes: 1)));
    final b = await repo.saveFinished(s);

    expect((await repo.runs()).map((r) => r.id), [b, a]);
  });

  test('deleting a route keeps the summary and other routes', () async {
    final a = await repo.saveFinished(_finishedRun());
    final b = await repo.saveFinished(_finishedRun(fixes: 10));
    final deletedAt = DateTime.utc(2026, 12, 21);

    await repo.deleteRoute(a, now: deletedAt);

    expect(await repo.route(a), isEmpty);
    final run = (await repo.run(a))!;
    expect(run.hasRoute, isFalse);
    expect(run.distanceMeters, greaterThan(0));
    expect((await repo.run(b))!.hasRoute, isTrue);
    expect(await repo.route(b), isNotEmpty);
  });

  test('deleting a route twice is harmless', () async {
    final id = await repo.saveFinished(_finishedRun());

    await repo.deleteRoute(id, now: DateTime.utc(2026, 12, 21));
    await repo.deleteRoute(id, now: DateTime.utc(2026, 12, 22));

    final row = await (db.select(
      db.runRecords,
    )..where((r) => r.id.equals(id))).getSingle();
    expect(row.routeDeletedAt, DateTime.utc(2026, 12, 21));
  });

  test('nothing is deleted without being asked', () async {
    final id = await repo.saveFinished(_finishedRun());
    await repo.saveFinished(_finishedRun(fixes: 5));

    expect(await repo.route(id), isNotEmpty);
    expect(await repo.runs(), hasLength(2));
  });
}
