import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/database/database_provider.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

void main() {
  // The interim plan settings: Tuesday 15.12. is the first run, Thursday
  // 17.12. the second main run and Friday 18.12. a rest day.
  final thursday = DateTime(2026, 12, 17, 9);

  ProviderContainer containerWith(AppDatabase db, {DateTime? now}) {
    return ProviderContainer.test(
      overrides: [
        planSettingsProvider.overrideWithValue(testPlanSettings),
        appDatabaseProvider.overrideWithValue(db),
        nowProvider.overrideWithValue(now ?? thursday),
      ],
    );
  }

  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('loads the date, the plan, the sessions and the ticks', () async {
    final repository = TrainingSessionRepository(db);
    await repository.add(
      scheduledAt: DateTime(2026, 12, 17, 7),
      kind: SessionKind.strength,
      title: 'gym',
      plannedMinutes: 40,
    );
    await repository.add(
      scheduledAt: DateTime(2026, 12, 18, 7),
      kind: SessionKind.strength,
      title: 'tomorrow',
    );
    final container = containerWith(db);
    container.listen(todayViewModelProvider, (_, _) {});

    final state = await container.read(todayViewModelProvider.future);

    expect(state.date, DateTime(2026, 12, 17));
    expect(state.plan.phase, PlanPhase.active);
    expect(state.plan.runWalk!.kind, RunWalkKind.main);
    expect(state.isRestDay, isFalse);
    expect(state.sessions.map((s) => s.title), ['gym']);
    expect(state.otherSessions.map((s) => s.title), ['gym']);
    expect(state.runLog, isNull);
    expect(state.checkedExercises, isEmpty);
  });

  test('friday is a rest day with the morning routine', () async {
    final container = containerWith(db, now: DateTime(2026, 12, 18));
    container.listen(todayViewModelProvider, (_, _) {});

    final state = await container.read(todayViewModelProvider.future);

    expect(state.isRestDay, isTrue);
    expect(state.plan.runWalk, isNull);
    expect(state.plan.morningRoutine, isNotNull);
  });

  test('refresh picks up sessions added later', () async {
    final container = containerWith(db);
    container.listen(todayViewModelProvider, (_, _) {});
    expect(
      (await container.read(todayViewModelProvider.future)).sessions,
      isEmpty,
    );

    await TrainingSessionRepository(
      db,
    ).add(scheduledAt: thursday, kind: SessionKind.mobility, title: 'mobility');
    await container.read(todayViewModelProvider.notifier).refresh();

    expect(
      container.read(todayViewModelProvider).value?.sessions.single.title,
      'mobility',
    );
  });

  group('logging the run', () {
    test('shows the run as done at once and stores it', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      final write = model.setRunDone(done: true);

      // Before the write finished.
      expect(
        container.read(todayViewModelProvider).requireValue.isRunDone,
        isTrue,
      );
      await write;

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.isRunDone, isTrue);
      expect(state.runLog!.id, isPositive);
      expect(state.runLog!.plannedMinutes, state.plan.runWalk!.totalMinutes);
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(stored.single.kind, SessionKind.run);
      expect(stored.single.completedAt, thursday);
    });

    test('opens the run again and logs it a second time on one row', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.setRunDone(done: true);
      await model.setRunDone(done: false);
      expect(
        container.read(todayViewModelProvider).requireValue.isRunDone,
        isFalse,
      );
      expect(
        (await TrainingSessionRepository(
          db,
        ).sessionsOn(thursday)).single.isCompleted,
        isFalse,
      );

      await model.setRunDone(done: true);
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(stored, hasLength(1));
      expect(stored.single.isCompleted, isTrue);
    });

    test('quick taps on and off end on the last choice, in one row', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      final first = model.setRunDone(done: true);
      final second = model.setRunDone(done: false);
      await Future.wait([first, second]);

      expect(
        container.read(todayViewModelProvider).requireValue.isRunDone,
        isFalse,
      );
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(stored, hasLength(1));
      expect(stored.single.isCompleted, isFalse);
    });

    test('does nothing on a rest day', () async {
      final container = containerWith(db, now: DateTime(2026, 12, 18));
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);

      await container
          .read(todayViewModelProvider.notifier)
          .setRunDone(done: true);

      expect(
        await TrainingSessionRepository(db).sessionsOn(DateTime(2026, 12, 18)),
        isEmpty,
      );
    });

    test('goes back to the stored state when the write fails', () async {
      final repository = FakeTrainingSessionRepository()
        ..writeError = StateError('disk full');
      final container = ProviderContainer.test(
        overrides: [
          planSettingsProvider.overrideWithValue(testPlanSettings),
          trainingSessionRepositoryProvider.overrideWithValue(repository),
          trainingLogRepositoryProvider.overrideWithValue(
            FakeTrainingLogRepository(),
          ),
          morningRoutineRepositoryProvider.overrideWithValue(
            FakeMorningRoutineRepository(),
          ),
          nowProvider.overrideWithValue(thursday),
        ],
      );
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);

      await container
          .read(todayViewModelProvider.notifier)
          .setRunDone(done: true);
      await container.read(todayViewModelProvider.future);

      expect(
        container.read(todayViewModelProvider).requireValue.isRunDone,
        isFalse,
      );
    });
  });

  test('logs another stored session as done and open', () async {
    final id = await TrainingSessionRepository(
      db,
    ).add(scheduledAt: thursday, kind: SessionKind.strength, title: 'gym');
    final container = containerWith(db);
    container.listen(todayViewModelProvider, (_, _) {});
    await container.read(todayViewModelProvider.future);
    final model = container.read(todayViewModelProvider.notifier);

    await model.setSessionDone(id, done: true);
    expect(
      container
          .read(todayViewModelProvider)
          .requireValue
          .otherSessions
          .single
          .isCompleted,
      isTrue,
    );
    expect(
      (await TrainingSessionRepository(
        db,
      ).sessionsOn(thursday)).single.isCompleted,
      isTrue,
    );

    await model.setSessionDone(id, done: false);
    expect(
      (await TrainingSessionRepository(
        db,
      ).sessionsOn(thursday)).single.isCompleted,
      isFalse,
    );
  });

  group('morning routine ticks', () {
    final friday = DateTime(2026, 12, 18, 7);

    test('tick, persist and untick', () async {
      final container = containerWith(db, now: friday);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);
      final repository = MorningRoutineRepository(db);

      final write = model.setExerciseChecked(Exercise.catCow, checked: true);
      expect(
        container.read(todayViewModelProvider).requireValue.checkedExercises,
        {Exercise.catCow},
      );
      await write;
      expect(await repository.checkedOn(friday), {Exercise.catCow});

      await model.setExerciseChecked(Exercise.catCow, checked: false);
      expect(
        container.read(todayViewModelProvider).requireValue.checkedExercises,
        isEmpty,
      );
      expect(await repository.checkedOn(friday), isEmpty);
    });

    test('ticks of earlier visits are loaded', () async {
      await MorningRoutineRepository(
        db,
      ).setChecked(friday, Exercise.plank, checked: true);
      final container = containerWith(db, now: friday);
      container.listen(todayViewModelProvider, (_, _) {});

      final state = await container.read(todayViewModelProvider.future);

      expect(state.checkedExercises, {Exercise.plank});
    });

    test('a failed write puts the tick back', () async {
      final routine = FakeMorningRoutineRepository()
        ..writeError = StateError('x');
      final container = ProviderContainer.test(
        overrides: [
          planSettingsProvider.overrideWithValue(testPlanSettings),
          trainingSessionRepositoryProvider.overrideWithValue(
            FakeTrainingSessionRepository(),
          ),
          trainingLogRepositoryProvider.overrideWithValue(
            FakeTrainingLogRepository(),
          ),
          morningRoutineRepositoryProvider.overrideWithValue(routine),
          nowProvider.overrideWithValue(friday),
        ],
      );
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);

      await container
          .read(todayViewModelProvider.notifier)
          .setExerciseChecked(Exercise.catCow, checked: true);
      await container.read(todayViewModelProvider.future);

      expect(
        container.read(todayViewModelProvider).requireValue.checkedExercises,
        isEmpty,
      );
    });
  });

  group('after the clock moved past midnight', () {
    late DateTime current;
    late ProviderContainer container;

    setUp(() {
      current = DateTime(2026, 12, 17, 23, 59);
      container = ProviderContainer.test(
        overrides: [
          planSettingsProvider.overrideWithValue(testPlanSettings),
          trainingSessionRepositoryProvider.overrideWithValue(
            FakeTrainingSessionRepository(),
          ),
          trainingLogRepositoryProvider.overrideWithValue(
            FakeTrainingLogRepository(),
          ),
          morningRoutineRepositoryProvider.overrideWithValue(
            FakeMorningRoutineRepository(),
          ),
          nowProvider.overrideWith((ref) => current),
        ],
      );
      container.listen(todayViewModelProvider, (_, _) {});
    });

    test('refresh shows the new day', () async {
      expect(
        (await container.read(todayViewModelProvider.future)).isRestDay,
        isFalse,
      );

      current = DateTime(2026, 12, 18, 0, 1);
      await container.read(todayViewModelProvider.notifier).refresh();

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.date, DateTime(2026, 12, 18));
      expect(state.isRestDay, isTrue);
    });

    test('checkForNewDay shows the new day', () async {
      await container.read(todayViewModelProvider.future);

      current = DateTime(2026, 12, 18, 7);
      await container.read(todayViewModelProvider.notifier).checkForNewDay();

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.date, DateTime(2026, 12, 18));
      expect(state.isRestDay, isTrue);
    });

    test('checkForNewDay keeps the state on the same day', () async {
      final before = await container.read(todayViewModelProvider.future);

      current = DateTime(2026, 12, 17, 23, 59, 30);
      await container.read(todayViewModelProvider.notifier).checkForNewDay();

      final after = container.read(todayViewModelProvider);
      expect(after.isLoading, isFalse);
      expect(after.requireValue, same(before));
    });
  });

  group('saveRunLog', () {
    const done = TrainingLog(
      outcome: LogOutcome.done,
      feel: 7,
      pain: PainLevel.amber,
      note: 'left calf tight',
      durationMinutes: 39,
    );

    test('creates the run row, marks it done and stores the log', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      final write = model.saveRunLog(done);

      // Before the write finished.
      final early = container.read(todayViewModelProvider).requireValue;
      expect(early.isRunDone, isTrue);
      expect(early.runLogEntry, done);
      await write;

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.isRunDone, isTrue);
      expect(state.isRunSkipped, isFalse);
      expect(state.runLogEntry, done);
      expect(state.runLog!.id, isPositive);
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(stored.single.completedAt, thursday);
      expect(await TrainingLogRepository(db).logsFor([stored.single.id]), {
        stored.single.id: done,
      });
    });

    test('a skipped log leaves the run open and shows it as skipped', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.saveRunLog(const TrainingLog(outcome: LogOutcome.skipped));

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.isRunDone, isFalse);
      expect(state.isRunSkipped, isTrue);
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(stored.single.isCompleted, isFalse);
    });

    test('a later log replaces the earlier one on the same row', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.setRunDone(done: true);
      await model.saveRunLog(done);
      const skipped = TrainingLog(outcome: LogOutcome.skipped);
      await model.saveRunLog(skipped);

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.isRunDone, isFalse);
      expect(state.runLogEntry, skipped);
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(stored, hasLength(1));
      expect(await TrainingLogRepository(db).logsFor([stored.single.id]), {
        stored.single.id: skipped,
      });
    });

    test('ticking the run done again wins over an older skip', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.saveRunLog(const TrainingLog(outcome: LogOutcome.skipped));
      await model.setRunDone(done: true);

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.isRunDone, isTrue);
      expect(state.isRunSkipped, isFalse);
    });

    test('loads a stored log with the day', () async {
      final sessions = TrainingSessionRepository(db);
      final id = await sessions.add(
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.run,
        title: 'main run',
        completedAt: thursday,
      );
      await TrainingLogRepository(db).save(id, done);
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});

      final state = await container.read(todayViewModelProvider.future);

      expect(state.runLogEntry, done);
    });

    test('does nothing on a rest day', () async {
      final container = containerWith(db, now: DateTime(2026, 12, 18));
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);

      await container.read(todayViewModelProvider.notifier).saveRunLog(done);

      expect(
        await TrainingSessionRepository(db).sessionsOn(DateTime(2026, 12, 18)),
        isEmpty,
      );
    });

    test('unticking the run brings a done log back in step', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.saveRunLog(done);
      await model.setRunDone(done: false);

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.isRunDone, isFalse);
      expect(state.runLogEntry, done.withOutcome(LogOutcome.skipped));
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(
        (await TrainingLogRepository(db).logsFor([stored.single.id])).values,
        [done.withOutcome(LogOutcome.skipped)],
      );
    });

    test('ticking the run brings a skipped log back in step', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.saveRunLog(const TrainingLog(outcome: LogOutcome.skipped));
      await model.setRunDone(done: true);

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.runLogEntry?.outcome, LogOutcome.done);
      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(
        (await TrainingLogRepository(
          db,
        ).logsFor([stored.single.id])).values.single.outcome,
        LogOutcome.done,
      );
    });

    test('ticking a run without a log writes no log', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.setRunDone(done: true);
      await model.setRunDone(done: false);

      final stored = await TrainingSessionRepository(db).sessionsOn(thursday);
      expect(
        await TrainingLogRepository(db).logsFor([stored.single.id]),
        <int, TrainingLog>{},
      );
    });

    test(
      'reports false when the log write fails after the run write',
      () async {
        final sessions = FakeTrainingSessionRepository();
        final logs = FakeTrainingLogRepository()..writeError = StateError('x');
        final container = ProviderContainer.test(
          overrides: [
            planSettingsProvider.overrideWithValue(testPlanSettings),
            nowProvider.overrideWithValue(thursday),
            trainingSessionRepositoryProvider.overrideWithValue(sessions),
            trainingLogRepositoryProvider.overrideWithValue(logs),
            morningRoutineRepositoryProvider.overrideWithValue(
              FakeMorningRoutineRepository(),
            ),
          ],
        );
        container.listen(todayViewModelProvider, (_, _) {});
        await container.read(todayViewModelProvider.future);

        final saved = await container
            .read(todayViewModelProvider.notifier)
            .saveRunLog(done);

        expect(saved, isFalse);
      },
    );

    test('reports true when everything was written', () async {
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);

      final saved = await container
          .read(todayViewModelProvider.notifier)
          .saveRunLog(done);

      expect(saved, isTrue);
    });
  });

  group('saveSessionLog', () {
    test('logs a session other than the run and marks it done', () async {
      final sessions = TrainingSessionRepository(db);
      final id = await sessions.add(
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.strength,
        title: 'strength',
      );
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      const log = TrainingLog(outcome: LogOutcome.done, feel: 8);

      final saved = await container
          .read(todayViewModelProvider.notifier)
          .saveSessionLog(id, log);

      expect(saved, isTrue);
      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.logs[id], log);
      expect(state.otherSessions.single.isCompleted, isTrue);
      expect(await TrainingLogRepository(db).logsFor([id]), {id: log});
      expect((await sessions.sessionsOn(thursday)).single.isCompleted, isTrue);
    });

    test('unticking a session brings a done log back in step', () async {
      final sessions = TrainingSessionRepository(db);
      final id = await sessions.add(
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.strength,
        title: 'strength',
      );
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);
      const log = TrainingLog(outcome: LogOutcome.done, feel: 8);

      await model.saveSessionLog(id, log);
      await model.setSessionDone(id, done: false);

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.logs[id], log.withOutcome(LogOutcome.skipped));
      expect(await TrainingLogRepository(db).logsFor([id]), {
        id: log.withOutcome(LogOutcome.skipped),
      });
    });

    test('ticking a session brings a skipped log back in step', () async {
      final sessions = TrainingSessionRepository(db);
      final id = await sessions.add(
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.strength,
        title: 'strength',
      );
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.saveSessionLog(
        id,
        const TrainingLog(outcome: LogOutcome.skipped),
      );
      await model.setSessionDone(id, done: true);

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.logs[id]?.outcome, LogOutcome.done);
      expect(
        (await TrainingLogRepository(db).logsFor([id]))[id]?.outcome,
        LogOutcome.done,
      );
    });

    test('ticking a session without a log writes no log', () async {
      final sessions = TrainingSessionRepository(db);
      final id = await sessions.add(
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.strength,
        title: 'strength',
      );
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      await model.setSessionDone(id, done: true);
      await model.setSessionDone(id, done: false);

      expect(
        await TrainingLogRepository(db).logsFor([id]),
        <int, TrainingLog>{},
      );
    });

    test('a skipped log leaves the session open', () async {
      final sessions = TrainingSessionRepository(db);
      final id = await sessions.add(
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.mobility,
        title: 'mobility',
      );
      final container = containerWith(db);
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);

      await container
          .read(todayViewModelProvider.notifier)
          .saveSessionLog(id, const TrainingLog(outcome: LogOutcome.skipped));

      final state = container.read(todayViewModelProvider).requireValue;
      expect(state.otherSessions.single.isCompleted, isFalse);
    });
  });
}
