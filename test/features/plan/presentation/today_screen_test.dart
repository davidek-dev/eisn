import 'dart:async';

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_screen.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

Widget _app(
  TrainingSessionRepository repository,
  DateTime now, {
  DateTime Function()? clock,
  MorningRoutineRepository? routine,
  TrainingLogRepository? logs,
  PlanSettings? settings,
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      planSettingsProvider.overrideWithValue(settings ?? testPlanSettings),
      trainingSessionRepositoryProvider.overrideWithValue(repository),
      trainingLogRepositoryProvider.overrideWithValue(
        logs ?? FakeTrainingLogRepository(),
      ),
      morningRoutineRepositoryProvider.overrideWithValue(
        routine ?? FakeMorningRoutineRepository(),
      ),
      if (clock != null)
        nowProvider.overrideWith((ref) => clock())
      else
        nowProvider.overrideWithValue(now),
    ],
    child: MaterialApp(
      theme: EisnTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: TodayScreen()),
    ),
  );
}

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(EisnSessionRow));

bool _checked(WidgetTester tester, String title) {
  final row = tester.widget<EisnSessionRow>(_row(title));
  return row.checked;
}

void main() {
  // Tall enough for the week strip and the whole day.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      ..physicalSize = const Size(2400, 4800)
      ..devicePixelRatio = 3;
  });
  tearDown(
    () => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
        .reset(),
  );

  final thursday = DateTime(2026, 12, 17, 9);
  final friday = DateTime(2026, 12, 18, 9);

  group('a run day', () {
    testWidgets('a long run without walk breaks reads as minutes', (
      tester,
    ) async {
      final settings = testPlanSettings.withGoal(
        RaceDistance.fiveKm,
        testPlanSettings
            .lengthLimits(RaceDistance.fiveKm)
            .shortestEnd(testPlanSettings.runWalkStart),
      );
      final day = generateRunWalkPlan(
        start: settings.runWalkStart,
        end: settings.endDate!,
        runDays: settings.runDays,
        extension: settings.extension,
      ).firstWhere((d) => d.session?.interval.walkSeconds == 0);
      final interval = day.session!.interval;
      final minutes = (interval.repeats * interval.runSeconds / 60).round();

      await tester.pumpWidget(
        _app(
          FakeTrainingSessionRepository(),
          day.date.toLocalDateTime(hour: 9),
          settings: settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('$minutes min run without a break'), findsOneWidget);
      expect(find.textContaining('s walk'), findsNothing);
    });

    testWidgets('shows the run with exact intervals and its steps', (
      tester,
    ) async {
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));
      await tester.pumpAndSettle();

      expect(find.text('today'), findsOneWidget);
      expect(find.text('thursday, december 17'), findsOneWidget);
      expect(find.text('main run'), findsOneWidget);
      expect(find.text('8 x 60 s run / 120 s walk'), findsOneWidget);
      expect(find.text('39 min in total'), findsOneWidget);
      // Warm-up before and cool-down plus stretching after the run.
      expect(find.text('5 min brisk walk'), findsOneWidget);
      expect(find.text('5 min walk'), findsOneWidget);
      expect(find.text('5 min stretching'), findsOneWidget);
      expect(find.text('calf stretch at the wall: 2 x 30 s'), findsOneWidget);
      expect(
        find.text('kneeling hip flexor stretch: 2 x 30 s per side'),
        findsOneWidget,
      );
      expect(find.text('rest day'), findsNothing);
      expect(find.text('morning routine'), findsNothing);
    });

    testWidgets('offers to start the run until it is done', (tester) async {
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));
      await tester.pumpAndSettle();
      expect(find.text('start run'), findsOneWidget);

      await tester.pumpWidget(
        _app(
          FakeTrainingSessionRepository(
            sessions: [
              TrainingSession(
                id: 1,
                scheduledAt: DateTime(2026, 12, 17),
                kind: SessionKind.run,
                title: 'main run',
                plannedMinutes: 39,
                completedAt: thursday,
              ),
            ],
          ),
          thursday,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('start run'), findsNothing);
    });

    testWidgets('an easy run ends with runner strength', (tester) async {
      await tester.pumpWidget(
        _app(FakeTrainingSessionRepository(), DateTime(2026, 12, 19, 9)),
      );
      await tester.pumpAndSettle();

      expect(find.text('easy run'), findsOneWidget);
      expect(find.text('5 x 60 s run / 120 s walk'), findsOneWidget);
      expect(find.text('5 min runner strength'), findsOneWidget);
    });

    testWidgets('tapping the run logs it at once, then stores it', (
      tester,
    ) async {
      final repository = FakeTrainingSessionRepository()
        ..writeGate = Completer<void>();
      await tester.pumpWidget(_app(repository, thursday));
      await tester.pumpAndSettle();
      expect(_checked(tester, 'main run'), isFalse);

      await tester.tap(find.text('main run'));
      await tester.pump();

      // Shown as done before the write finished.
      expect(_checked(tester, 'main run'), isTrue);
      expect(repository.sessions, isEmpty);

      repository.writeGate!.complete();
      await tester.pumpAndSettle();

      expect(_checked(tester, 'main run'), isTrue);
      expect(repository.sessions.single.kind, SessionKind.run);
      expect(repository.sessions.single.isCompleted, isTrue);
    });

    testWidgets('tapping a logged run opens it again', (tester) async {
      final repository = FakeTrainingSessionRepository(
        sessions: [
          TrainingSession(
            id: 7,
            scheduledAt: DateTime(2026, 12, 17),
            kind: SessionKind.run,
            title: 'main run',
            completedAt: DateTime(2026, 12, 17, 8),
          ),
        ],
      );
      await tester.pumpWidget(_app(repository, thursday));
      await tester.pumpAndSettle();
      expect(_checked(tester, 'main run'), isTrue);

      await tester.tap(find.text('main run'));
      await tester.pumpAndSettle();

      expect(_checked(tester, 'main run'), isFalse);
      expect(repository.sessions.single.isCompleted, isFalse);
    });

    testWidgets('the tick goes back when the write fails', (tester) async {
      final repository = FakeTrainingSessionRepository()
        ..writeError = StateError('disk full');
      await tester.pumpWidget(_app(repository, thursday));
      await tester.pumpAndSettle();

      await tester.tap(find.text('main run'));
      await tester.pumpAndSettle();

      expect(_checked(tester, 'main run'), isFalse);
    });

    testWidgets('lists other stored sessions of the day', (tester) async {
      final repository = FakeTrainingSessionRepository(
        sessions: [
          TrainingSession(
            id: 1,
            scheduledAt: DateTime(2026, 12, 17, 18),
            kind: SessionKind.strength,
            title: 'gym',
            plannedMinutes: 40,
          ),
        ],
      );
      await tester.pumpWidget(_app(repository, thursday));
      await tester.pumpAndSettle();

      expect(find.text('gym'), findsOneWidget);
      expect(find.text('40 min'), findsOneWidget);

      await tester.ensureVisible(find.text('gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('gym'));
      await tester.pumpAndSettle();
      expect(repository.sessions.single.isCompleted, isTrue);
    });
  });

  group('logging how it went', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.ensureVisible(find.text('log how it went'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('log how it went'));
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(find.text('save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('save'));
      await tester.pumpAndSettle();
    }

    testWidgets('a skipped run keeps the run open and shows what was logged', (
      tester,
    ) async {
      final sessions = FakeTrainingSessionRepository();
      final logs = FakeTrainingLogRepository();
      await tester.pumpWidget(_app(sessions, thursday, logs: logs));
      await tester.pumpAndSettle();

      await openSheet(tester);
      expect(find.text('how did it go?'), findsOneWidget);
      // Distance and duration only make sense for a run that was done.
      expect(find.text('distance (km)'), findsOneWidget);
      await tester.tap(find.text('skipped'));
      await tester.pumpAndSettle();
      expect(find.text('distance (km)'), findsNothing);

      await tester.ensureVisible(find.text('some pain, mild, stays the same'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('some pain, mild, stays the same'));
      await tester.pumpAndSettle();
      await save(tester);

      expect(find.text('how did it go?'), findsNothing);
      expect(
        logs.logs.values.single,
        const TrainingLog(outcome: LogOutcome.skipped, pain: PainLevel.amber),
      );
      expect(sessions.sessions.single.isCompleted, isFalse);
      expect(_checked(tester, 'main run'), isFalse);
      // The summary under the run, with the words next to the pain dot.
      expect(find.text('skipped'), findsOneWidget);
      expect(find.byType(EisnPainIndicator), findsOneWidget);
      expect(find.text('some pain'), findsOneWidget);
      expect(find.text('edit log'), findsOneWidget);
    });

    testWidgets('skip this run logs it as skipped and shows what the plan '
        'does next', (tester) async {
      final sessions = FakeTrainingSessionRepository();
      final logs = FakeTrainingLogRepository();
      await tester.pumpWidget(_app(sessions, thursday, logs: logs));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('skip this run'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('skip this run'));
      await tester.pumpAndSettle();

      expect(
        logs.logs.values.single,
        const TrainingLog(outcome: LogOutcome.skipped),
      );
      expect(sessions.sessions.single.isCompleted, isFalse);
      expect(find.text('skipped'), findsOneWidget);
      // Once logged, the skip button is gone: the log can be edited.
      expect(find.text('skip this run'), findsNothing);
    });

    Future<void> pumpSkipped(
      WidgetTester tester,
      DateTime now,
      String title,
    ) async {
      final sessions = FakeTrainingSessionRepository(
        sessions: [
          TrainingSession(
            id: 7,
            scheduledAt: DateTime(now.year, now.month, now.day),
            kind: SessionKind.run,
            title: title,
          ),
        ],
      );
      final logs = FakeTrainingLogRepository(
        {7: const TrainingLog(outcome: LogOutcome.skipped)},
        {PlanDate(now.year, now.month, now.day)},
      );
      await tester.pumpWidget(_app(sessions, now, logs: logs));
      await tester.pumpAndSettle();
    }

    testWidgets('a skipped run says the next run repeats the session', (
      tester,
    ) async {
      // Thursday 17.12.: main run, the next main run is far longer.
      await pumpSkipped(tester, thursday, 'main run');

      final message = find.text(
        'the next run repeats this session, so the plan never jumps ahead.',
      );
      await tester.ensureVisible(message);
      expect(message, findsOneWidget);
    });

    testWidgets('a skipped run says the plan carries on when it can', (
      tester,
    ) async {
      // Wednesday 16.12.: easy run, the next easy run is as long.
      await pumpSkipped(tester, DateTime(2026, 12, 16, 9), 'easy run');

      final message = find.text('the plan carries on with the next session.');
      await tester.ensureVisible(message);
      expect(message, findsOneWidget);
    });

    testWidgets('a done run is stored with its numbers and marked done', (
      tester,
    ) async {
      final sessions = FakeTrainingSessionRepository();
      final logs = FakeTrainingLogRepository();
      await tester.pumpWidget(_app(sessions, thursday, logs: logs));
      await tester.pumpAndSettle();

      await openSheet(tester);
      await tester.tap(find.byType(Slider));
      await tester.enterText(
        find.widgetWithText(TextField, 'sleep (hours)'),
        '7,5',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'distance (km)'),
        '4.2',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'duration (min)'),
        '39',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'note'),
        '  left calf tight  ',
      );
      await tester.ensureVisible(find.text('no pain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('no pain'));
      await tester.pumpAndSettle();
      await save(tester);

      final log = logs.logs.values.single;
      expect(log.outcome, LogOutcome.done);
      expect(log.feel, isNotNull);
      expect(log.sleepHours, 7.5);
      expect(log.distanceMeters, 4200);
      expect(log.durationMinutes, 39);
      expect(log.note, 'left calf tight');
      expect(log.pain, PainLevel.green);
      expect(sessions.sessions.single.isCompleted, isTrue);
      expect(_checked(tester, 'main run'), isTrue);
      expect(find.text('feel ${log.feel} of 10'), findsOneWidget);
    });

    testWidgets('red pain tells the user to stop', (tester) async {
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));
      await tester.pumpAndSettle();

      await openSheet(tester);
      expect(find.textContaining('reason to stop'), findsNothing);
      await tester.ensureVisible(find.text('stop, gets worse'));
      await tester.tap(find.text('stop, gets worse'));
      await tester.pumpAndSettle();

      expect(find.textContaining('reason to stop'), findsOneWidget);
    });

    testWidgets('an invalid number blocks saving and says why', (tester) async {
      final logs = FakeTrainingLogRepository();
      await tester.pumpWidget(
        _app(FakeTrainingSessionRepository(), thursday, logs: logs),
      );
      await tester.pumpAndSettle();

      await openSheet(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'sleep (hours)'),
        '30',
      );
      await tester.pumpAndSettle();

      expect(find.text('enter a valid number'), findsOneWidget);

      // A distance beyond a sane run is refused too, not rounded to an int.
      await tester.enterText(
        find.widgetWithText(TextField, 'sleep (hours)'),
        '7',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'distance (km)'),
        '1e30',
      );
      await tester.pumpAndSettle();
      expect(find.text('enter a valid number'), findsOneWidget);
      await tester.ensureVisible(find.text('save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('save'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('how did it go?'), findsOneWidget);
      expect(logs.logs, isEmpty);
    });

    testWidgets('dismissing the sheet stores nothing', (tester) async {
      final logs = FakeTrainingLogRepository();
      final sessions = FakeTrainingSessionRepository();
      await tester.pumpWidget(_app(sessions, thursday, logs: logs));
      await tester.pumpAndSettle();

      await openSheet(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('how did it go?'), findsNothing);
      expect(logs.logs, isEmpty);
      expect(sessions.sessions, isEmpty);
    });

    testWidgets('an existing log fills the sheet again for editing', (
      tester,
    ) async {
      final run = TrainingSession(
        id: 7,
        scheduledAt: DateTime(2026, 12, 17),
        kind: SessionKind.run,
        title: 'main run',
        completedAt: thursday,
      );
      final logs = FakeTrainingLogRepository({
        7: const TrainingLog(
          outcome: LogOutcome.done,
          feel: 8,
          sleepHours: 6.5,
          pain: PainLevel.red,
          note: 'sharp pain',
          distanceMeters: 3500,
          durationMinutes: 32,
        ),
      });
      await tester.pumpWidget(
        _app(
          FakeTrainingSessionRepository(sessions: [run]),
          thursday,
          logs: logs,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('feel 8 of 10'), findsOneWidget);
      expect(find.text('stop'), findsOneWidget);
      await tester.ensureVisible(find.text('edit log'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('edit log'));
      await tester.pumpAndSettle();

      expect(find.text('8 of 10'), findsOneWidget);
      expect(find.text('6.5'), findsOneWidget);
      expect(find.text('3.5'), findsOneWidget);
      expect(find.text('32'), findsOneWidget);
      expect(find.text('sharp pain'), findsOneWidget);
    });

    testWidgets('fits at 200 % text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));
      await tester.pumpAndSettle();

      await openSheet(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('logging other sessions and polish', () {
    final strength = TrainingSession(
      id: 9,
      scheduledAt: DateTime(2026, 12, 18),
      kind: SessionKind.strength,
      title: 'strength',
    );

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    testWidgets('a strength session has its own log button', (tester) async {
      final sessions = FakeTrainingSessionRepository(sessions: [strength]);
      final logs = FakeTrainingLogRepository();
      await tester.pumpWidget(_app(sessions, friday, logs: logs));
      await tester.pumpAndSettle();

      await tapText(tester, 'log how it went');
      await tapText(tester, 'save');

      expect(logs.logs[9]?.outcome, LogOutcome.done);
      expect(sessions.sessions.single.isCompleted, isTrue);
      expect(find.text('edit log'), findsOneWidget);
    });

    testWidgets('a failed log write tells the user', (tester) async {
      final sessions = FakeTrainingSessionRepository(sessions: [strength]);
      final logs = FakeTrainingLogRepository()..writeError = StateError('x');
      await tester.pumpWidget(_app(sessions, friday, logs: logs));
      await tester.pumpAndSettle();

      await tapText(tester, 'log how it went');
      await tapText(tester, 'save');

      expect(find.text('the log could not be saved'), findsOneWidget);
    });

    testWidgets('the feel score can be cleared again', (tester) async {
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));
      await tester.pumpAndSettle();
      await tapText(tester, 'log how it went');

      expect(find.text('clear'), findsNothing);
      expect(find.text('not set'), findsOneWidget);
      await tester.tap(find.byType(Slider));
      await tester.pumpAndSettle();
      expect(find.text('not set'), findsNothing);
      expect(find.text('clear'), findsOneWidget);

      await tester.tap(find.text('clear'));
      await tester.pumpAndSettle();

      expect(find.text('not set'), findsOneWidget);
      expect(find.text('clear'), findsNothing);
    });

    testWidgets('each pain option shows its traffic light dot', (tester) async {
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));
      await tester.pumpAndSettle();
      await tapText(tester, 'log how it went');

      final radios = tester.widgetList<EisnRadio<PainLevel>>(
        find.byType(EisnRadio<PainLevel>),
      );
      expect(radios, hasLength(3));
      expect(radios.every((r) => r.leading != null), isTrue);
    });
  });

  group('a rest day', () {
    testWidgets('shows the rest day and the morning routine checklist', (
      tester,
    ) async {
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), friday));
      await tester.pumpAndSettle();

      expect(find.text('rest day'), findsOneWidget);
      expect(find.text('no run today. a walk is fine.'), findsOneWidget);
      expect(find.text('main run'), findsNothing);
      expect(find.text('morning routine'), findsOneWidget);
      expect(find.text('cat-cow'), findsOneWidget);
      expect(find.text('1 x 10'), findsOneWidget);
      expect(find.text('plank'), findsOneWidget);
    });

    testWidgets('ticking an exercise shows it at once and stores it', (
      tester,
    ) async {
      final routine = FakeMorningRoutineRepository();
      await tester.pumpWidget(
        _app(FakeTrainingSessionRepository(), friday, routine: routine),
      );
      await tester.pumpAndSettle();
      expect(_checked(tester, 'cat-cow'), isFalse);

      await tester.tap(find.text('cat-cow'));
      await tester.pump();
      expect(_checked(tester, 'cat-cow'), isTrue);
      await tester.pumpAndSettle();

      expect(routine.checked, {Exercise.catCow});

      await tester.tap(find.text('cat-cow'));
      await tester.pumpAndSettle();
      expect(_checked(tester, 'cat-cow'), isFalse);
      expect(routine.checked, isEmpty);
    });

    testWidgets('shows earlier ticks', (tester) async {
      await tester.pumpWidget(
        _app(
          FakeTrainingSessionRepository(),
          friday,
          routine: FakeMorningRoutineRepository({Exercise.plank}),
        ),
      );
      await tester.pumpAndSettle();

      expect(_checked(tester, 'plank'), isTrue);
      expect(_checked(tester, 'cat-cow'), isFalse);
    });

    testWidgets('fits at 200 % text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(FakeTrainingSessionRepository(), friday));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('rest day'), findsOneWidget);
    });
  });

  group('outside the plan', () {
    testWidgets('before the first run', (tester) async {
      await tester.pumpWidget(
        _app(FakeTrainingSessionRepository(), DateTime(2026, 12, 14, 9)),
      );
      await tester.pumpAndSettle();

      expect(find.text('no run planned yet'), findsOneWidget);
      expect(find.text('rest day'), findsNothing);
    });

    testWidgets('after the last run', (tester) async {
      await tester.pumpWidget(
        _app(FakeTrainingSessionRepository(), DateTime(2026, 12, 31, 9)),
      );
      await tester.pumpAndSettle();

      expect(find.text('no more runs planned'), findsOneWidget);
    });
  });

  testWidgets('shows placeholders while loading, then the content', (
    tester,
  ) async {
    final repository = FakeTrainingSessionRepository()
      ..gate = Completer<void>();
    await tester.pumpWidget(_app(repository, thursday));
    await tester.pump();

    expect(find.byType(EisnSkeleton), findsWidgets);
    expect(find.bySemanticsLabel("loading today's sessions"), findsOneWidget);
    expect(find.text('main run'), findsNothing);

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(EisnSkeleton), findsNothing);
    expect(find.text('main run'), findsOneWidget);
  });

  testWidgets('shows an error when the sessions cannot be loaded', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(error: StateError('db')), thursday),
    );
    await tester.pumpAndSettle();

    expect(find.text("could not load today's sessions"), findsOneWidget);
  });

  testWidgets('moves to the next day at midnight', (tester) async {
    var current = DateTime(2026, 12, 17, 23, 59, 30);
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(), current, clock: () => current),
    );
    await tester.pumpAndSettle();
    expect(find.text('thursday, december 17'), findsOneWidget);

    current = DateTime(2026, 12, 18, 0, 0, 1);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();

    expect(find.text('friday, december 18'), findsOneWidget);
    expect(find.text('rest day'), findsOneWidget);
  });

  testWidgets('shows the new day when the app resumes', (tester) async {
    var current = DateTime(2026, 12, 17, 22);
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(), current, clock: () => current),
    );
    await tester.pumpAndSettle();

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    current = DateTime(2026, 12, 18, 7);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(find.text('friday, december 18'), findsOneWidget);
    expect(find.text('rest day'), findsOneWidget);
  });

  group('while reloading', () {
    testWidgets('keeps the content when the day changes', (tester) async {
      var current = DateTime(2026, 12, 17, 22);
      final repository = FakeTrainingSessionRepository();
      await tester.pumpWidget(_app(repository, current, clock: () => current));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TodayScreen)),
      );

      final gate = repository.gate = Completer<void>();
      current = DateTime(2026, 12, 18, 7);
      unawaited(
        container.read(todayViewModelProvider.notifier).checkForNewDay(),
      );
      await tester.pump();

      expect(
        container.read(todayViewModelProvider),
        isA<AsyncLoading<DayState>>(),
      );
      // The old day stays up, with no placeholders in between.
      expect(find.text('thursday, december 17'), findsOneWidget);
      expect(find.text('main run'), findsOneWidget);
      expect(find.byType(EisnSkeleton), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('friday, december 18'), findsOneWidget);
      expect(find.text('main run'), findsNothing);
    });

    testWidgets('keeps the content on refresh', (tester) async {
      final repository = FakeTrainingSessionRepository();
      await tester.pumpWidget(_app(repository, thursday));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TodayScreen)),
      );

      final gate = repository.gate = Completer<void>();
      repository.sessions = [
        TrainingSession(
          id: 2,
          scheduledAt: DateTime(2026, 12, 17, 18),
          kind: SessionKind.mobility,
          title: 'mobility',
        ),
      ];
      unawaited(container.read(todayViewModelProvider.notifier).refresh());
      await tester.pump();

      expect(find.text('main run'), findsOneWidget);
      expect(find.byType(EisnSkeleton), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('mobility'), findsOneWidget);
    });
  });

  testWidgets('keeps the error when the app resumes after a failed load', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(error: StateError('db')), thursday),
    );
    await tester.pumpAndSettle();

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    // An unhandled async error from the resume callback would fail the test.
    expect(tester.takeException(), isNull);
    expect(find.text("could not load today's sessions"), findsOneWidget);
  });
}
