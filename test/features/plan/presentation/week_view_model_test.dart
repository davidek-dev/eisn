import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/domain/week_plan.dart';
import 'package:eisn/features/plan/presentation/week_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

void main() {
  // Thursday 17.12.2026 is in week 3, Monday 14.12. to Sunday 20.12.
  final thursday = DateTime(2026, 12, 17, 9);

  ProviderContainer containerWith(
    FakeTrainingSessionRepository repository, {
    TrainingLogRepository? logs,
  }) {
    return ProviderContainer.test(
      overrides: [
        planSettingsProvider.overrideWithValue(testPlanSettings),
        trainingSessionRepositoryProvider.overrideWithValue(repository),
        trainingLogRepositoryProvider.overrideWithValue(
          logs ?? FakeTrainingLogRepository(),
        ),
        nowProvider.overrideWithValue(thursday),
      ],
    );
  }

  TrainingSession session(
    int id,
    DateTime at,
    SessionKind kind, {
    int? minutes,
    bool done = false,
  }) => TrainingSession(
    id: id,
    scheduledAt: at,
    kind: kind,
    title: kind.name,
    plannedMinutes: minutes,
    completedAt: done ? at : null,
  );

  Future<WeekState> load(ProviderContainer container, {int offset = 0}) async {
    final provider = weekViewModelProvider(offset);
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  test('loads this week with today and the planned minutes', () async {
    final state = await load(containerWith(FakeTrainingSessionRepository()));

    expect(state.today, PlanDate(2026, 12, 17));
    expect(state.week.weekIndex, 3);
    expect(state.week.monday, PlanDate(2026, 12, 14));
    expect(state.plannedMinutes, state.week.plannedMinutes);
    expect(state.doneMinutes, 0);
    expect(state.progress, 0);
  });

  test('offsets move by whole weeks', () async {
    final container = containerWith(FakeTrainingSessionRepository());

    final next = await load(container, offset: 1);
    final previous = await load(container, offset: -1);

    expect(next.week.weekIndex, 4);
    // mk.py has no deload week, so week 4 is not lighter than week 3.
    expect(next.week.focus, WeekFocus.build);
    expect(previous.week.weekIndex, 2);
    expect(previous.week.monday, PlanDate(2026, 12, 7));
  });

  test('counts done and planned minutes, sessions outside the week do '
      'not count', () async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        session(
          1,
          DateTime(2026, 12, 15, 7),
          SessionKind.run,
          minutes: 39,
          done: true,
        ),
        session(
          2,
          DateTime(2026, 12, 16, 18),
          SessionKind.strength,
          minutes: 40,
        ),
        session(
          3,
          DateTime(2026, 12, 21, 7),
          SessionKind.run,
          minutes: 99,
          done: true,
        ),
      ],
    );
    final state = await load(containerWith(repository));

    expect(state.sessions.map((s) => s.id), [1, 2]);
    expect(state.doneMinutes, 39);
    // Planned runs of the plan plus the 40 min strength session.
    expect(state.plannedMinutes, state.week.plannedMinutes + 40);
    expect(state.progress, closeTo(39 / state.plannedMinutes, 1e-9));
    expect(state.isRunDone(PlanDate(2026, 12, 15)), isTrue);
    expect(state.isRunDone(PlanDate(2026, 12, 17)), isFalse);
    expect(state.otherSessionsOn(PlanDate(2026, 12, 16)).map((s) => s.id), [2]);
    expect(state.otherSessionsOn(PlanDate(2026, 12, 15)), isEmpty);
  });

  test('progress is capped at 1 and 0 without a plan', () async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        session(
          1,
          DateTime(2026, 12, 15, 7),
          SessionKind.run,
          minutes: 500,
          done: true,
        ),
      ],
    );
    final state = await load(containerWith(repository));
    expect(state.progress, 1);

    final before = await load(
      containerWith(FakeTrainingSessionRepository()),
      offset: -2,
    );
    expect(before.plannedMinutes, 0);
    expect(before.progress, 0);
  });

  test('a second run log of a day counts as planned minutes too', () async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        session(
          1,
          DateTime(2026, 12, 15, 7),
          SessionKind.run,
          minutes: 39,
          done: true,
        ),
        session(
          2,
          DateTime(2026, 12, 15, 18),
          SessionKind.run,
          minutes: 20,
          done: true,
        ),
      ],
    );
    final state = await load(containerWith(repository));
    final tuesday = PlanDate(2026, 12, 15);

    expect(state.runLogOn(tuesday)?.id, 1);
    expect(state.otherSessionsOn(tuesday).map((s) => s.id), [2]);
    expect(state.doneMinutes, 59);
    expect(state.plannedMinutes, state.week.plannedMinutes + 20);
    expect(state.progress, closeTo(59 / state.plannedMinutes, 1e-9));
  });

  test('a completed run log wins over an open one on the same day', () async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        session(1, DateTime(2026, 12, 15, 7), SessionKind.run, minutes: 39),
        session(
          2,
          DateTime(2026, 12, 15, 18),
          SessionKind.run,
          minutes: 39,
          done: true,
        ),
      ],
    );
    final state = await load(containerWith(repository));
    final tuesday = PlanDate(2026, 12, 15);

    expect(state.runLogOn(tuesday)?.id, 2);
    expect(state.isRunDone(tuesday), isTrue);
  });

  test(
    'a run logged on a rest day is another session and is planned',
    () async {
      final repository = FakeTrainingSessionRepository(
        sessions: [
          session(
            1,
            DateTime(2026, 12, 18, 7), // Friday: rest day
            SessionKind.run,
            minutes: 30,
            done: true,
          ),
        ],
      );
      final state = await load(containerWith(repository));
      final friday = PlanDate(2026, 12, 18);

      expect(state.runLogOn(friday), isNull);
      expect(state.otherSessionsOn(friday).map((s) => s.id), [1]);
      expect(state.plannedMinutes, state.week.plannedMinutes + 30);
      expect(state.doneMinutes, 30);
    },
  );

  test('a failed load ends in the error state', () async {
    final container = containerWith(
      FakeTrainingSessionRepository(error: StateError('db')),
    );
    container.listen(weekViewModelProvider(0), (_, _) {});

    await expectLater(
      container.read(weekViewModelProvider(0).future),
      throwsStateError,
    );
  });

  test('the plan of the week adapts after skipped runs', () async {
    // Thursday 17.12. (main run, 8 min of running) is skipped. The next main
    // run is 12 min, more than 10 % over the 6 min done: Saturday repeats it.
    final container = containerWith(
      FakeTrainingSessionRepository(),
      logs: FakeTrainingLogRepository(null, {PlanDate(2026, 12, 17)}),
    );
    final week = (await container.read(weekViewModelProvider(0).future)).week;
    final thursday = week.days[3];

    expect(thursday.skip, SkipAdaptation.repeat);
    expect(week.days[5].runWalk, thursday.runWalk);
  });
}
