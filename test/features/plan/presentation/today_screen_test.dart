import 'dart:async';

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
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
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      planSettingsProvider.overrideWithValue(testPlanSettings),
      trainingSessionRepositoryProvider.overrideWithValue(repository),
      morningRoutineRepositoryProvider.overrideWithValue(
        routine ?? FakeMorningRoutineRepository(),
      ),
      if (clock != null)
        nowProvider.overrideWith((ref) => clock())
      else
        nowProvider.overrideWithValue(now),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: TodayScreen()),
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
  final thursday = DateTime(2026, 12, 17, 9);
  final friday = DateTime(2026, 12, 18, 9);

  group('a run day', () {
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
        isA<AsyncLoading<TodayState>>(),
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
