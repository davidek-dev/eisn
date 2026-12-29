import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_draft.dart';
import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:eisn/features/run/domain/run_profile.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 17, 9);
  final plan = IntervalPlan(const [
    IntervalSegment(RunPhase.walk, Duration(seconds: 60)),
    IntervalSegment(RunPhase.run, Duration(seconds: 120)),
  ]);

  // Invented fixes, nowhere near a real place.
  RunSession recorded(int seconds) {
    var session = RunSession.idle(plan: plan).start(start);
    for (var i = 0; i <= seconds; i++) {
      final at = start.add(Duration(seconds: i));
      session = session.addFix(
        PositionFix(
          latitude: 10 + i * 0.00004,
          longitude: 20,
          time: at,
          accuracyMeters: 3,
        ),
        at,
      );
    }
    return session;
  }

  test('intervals are read back as they were written', () {
    expect(encodeIntervals(plan), 'w60,r120');
    expect(decodeIntervals('w60,r120').segments, plan.segments);
    expect(encodeIntervals(IntervalPlan.none), isNull);
    expect(decodeIntervals('nonsense').isEmpty, isTrue);
  });

  group('a run that was cut off', () {
    late AppDatabase db;
    late RunRepository repository;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repository = RunRepository(db);
    });
    tearDown(() => db.close());

    test('is stored at the next start with its whole route', () async {
      final half = recorded(60);
      final whole = recorded(120);
      await repository.saveDraftPart(
        0,
        RunDraft.part(half, start.add(const Duration(seconds: 60)), from: 0),
      );
      await repository.saveDraftPart(
        1,
        RunDraft.part(
          whole,
          start.add(const Duration(seconds: 120)),
          from: half.route.length,
        ),
      );

      final id = await repository.recoverDraft();
      final run = await repository.run(id!);
      expect(run!.distanceMeters, closeTo(whole.distanceMeters, 0.01));
      expect(run.movingTime, const Duration(seconds: 120));
      expect(run.intervals.segments, plan.segments);
      expect(await repository.route(id), hasLength(whole.route.length));
      // Only once.
      expect(await repository.recoverDraft(), isNull);
    });

    test('survives one damaged part', () async {
      await repository.saveDraftPart(0, '{broken');
      await repository.saveDraftPart(
        1,
        RunDraft.part(
          recorded(90),
          start.add(const Duration(seconds: 90)),
          from: 0,
        ),
      );
      expect(await repository.recoverDraft(), isNotNull);
    });

    test('is not kept when it was started by accident', () async {
      await repository.saveDraftPart(
        0,
        RunDraft.part(
          RunSession.idle().start(start),
          start.add(const Duration(seconds: 4)),
          from: 0,
        ),
      );
      expect(await repository.recoverDraft(), isNull);
      expect(await repository.runs(), isEmpty);
    });

    test('is gone once the finished run is stored', () async {
      final session = recorded(60);
      final end = start.add(const Duration(seconds: 60));
      await repository.saveDraftPart(0, RunDraft.part(session, end, from: 0));
      await repository.saveFinished(session.finish(end));
      expect(await repository.recoverDraft(), isNull);
      expect(await repository.runs(), hasLength(1));
    });
  });

  test('slices add up to the run and know running from walking', () {
    final session = recorded(180);
    final slices = runSlices(
      session.route,
      moving: const Duration(seconds: 180),
      meters: session.distanceMeters,
      plan: plan,
      count: 18,
    );
    expect(slices, hasLength(18));
    expect(slices.last.meters, closeTo(session.distanceMeters, 0.5));
    expect(
      slices.fold(0.0, (s, e) => s + e.sliceMeters),
      closeTo(session.distanceMeters, 0.5),
    );
    expect(slices.first.phase, RunPhase.walk);
    expect(slices[10].phase, RunPhase.run);
    // 0.00004 degrees north per second are about 4.45 m.
    expect(runningPace(slices), closeTo(1000 / 4.45, 8));
    expect(
      runSlices(const [], moving: Duration.zero, meters: 0),
      isEmpty,
    );
  });
}
