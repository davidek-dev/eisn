import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/platform/screen_awake.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/cues/data/cue_providers.dart';
import 'package:eisn/features/cues/domain/cue.dart';
import 'package:eisn/features/guided/domain/guided_plan.dart';
import 'package:eisn/features/guided/domain/guided_source.dart';
import 'package:eisn/features/guided/presentation/guided_screen.dart';
import 'package:eisn/features/guided/presentation/guided_view_model.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../cues/fake_cue_service.dart';
import '../exercises/test_catalog.dart';
import '../plan/fake_training_session_repository.dart';
import '../plan/test_plan_settings.dart';
import '../settings/fake_settings_repository.dart';

class _FakeAwake implements ScreenAwake {
  bool on = false;

  @override
  Future<void> keepOn({required bool on}) async => this.on = on;
}

void main() {
  // Friday 18.12.2026: a rest day with the morning routine.
  final friday = DateTime(2026, 12, 18, 9);
  final thursday = DateTime(2026, 12, 17, 9);
  late DateTime wall;
  late FakeCueService cues;
  late FakeTrainingSessionRepository sessions;
  late FakeMorningRoutineRepository routine;
  late _FakeAwake awake;
  late ProviderContainer container;

  Future<void> pump(
    WidgetTester tester,
    GuidedSource source, {
    DateTime? now,
    double textScale = 1,
    Size size = const Size(412, 915),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    wall = now ?? friday;
    cues = FakeCueService();
    sessions = FakeTrainingSessionRepository();
    routine = FakeMorningRoutineRepository();
    awake = _FakeAwake();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        testCatalogOverride,
        planSettingsProvider.overrideWithValue(testPlanSettings),
        trainingSessionRepositoryProvider.overrideWithValue(sessions),
        trainingLogRepositoryProvider.overrideWithValue(
          FakeTrainingLogRepository(),
        ),
        morningRoutineRepositoryProvider.overrideWithValue(routine),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
        cueServiceProvider.overrideWithValue(cues),
        screenAwakeProvider.overrideWithValue(awake),
        guidedClockProvider.overrideWithValue(() => wall),
        nowProvider.overrideWithValue(now ?? friday),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EisnTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: GuidedScreen(source: source),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets [seconds] pass on the clock and on the timer.
  Future<void> run(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      wall = wall.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  GuidedState state(GuidedSource source) =>
      container.read(guidedViewModelProvider(source)).requireValue;

  Future<void> start(WidgetTester tester) async {
    await tester.tap(find.text('start'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('counts down, works, rests and ticks the plan', (tester) async {
    await pump(tester, GuidedSource.routine);
    expect(find.text('cat-cow'), findsOneWidget);
    expect(awake.on, isFalse);

    await start(tester);
    expect(awake.on, isTrue);
    expect(find.text('get ready'), findsOneWidget);
    expect(find.text('0:10'), findsOneWidget);
    expect(find.text('Start on hands and knees.'), findsOneWidget);

    await run(tester, 10);
    // Ten repetitions with the breath.
    expect(find.text('go'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(cues.played.map((p) => p.$1), [Cue.run]);

    await run(tester, 60);
    expect(cues.played.map((p) => p.$1), [Cue.run, Cue.walk]);
    expect(find.text('rest'), findsOneWidget);
    expect(find.text("world's greatest stretch"), findsOneWidget);
    // Ticked at once, not only at the end.
    expect(routine.checked, {Exercise.catCow});
    expect(sessions.sessions, isEmpty);
  });

  testWidgets('pause stands still, skip and back move', (tester) async {
    await pump(tester, GuidedSource.routine);
    await start(tester);
    await run(tester, 3);
    await tester.tap(find.text('pause'));
    await tester.pump();
    expect(awake.on, isFalse);
    await run(tester, 5);
    expect(find.text('paused'), findsOneWidget);
    expect(find.text('0:07'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('skip'));
    await tester.pump();
    expect(state(GuidedSource.routine).session.step.isWork, isTrue);
    await tester.tap(find.bySemanticsLabel('back'));
    await tester.pump();
    expect(
      state(GuidedSource.routine).session.step.kind,
      GuidedStepKind.ready,
    );
    await tester.tap(find.text('resume'));
    await tester.pump();
    expect(state(GuidedSource.routine).session.isRunning, isTrue);
  });

  testWidgets('pauses when the app goes to the background', (tester) async {
    await pump(tester, GuidedSource.routine);
    await start(tester);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(state(GuidedSource.routine).session.isRunning, isFalse);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(find.text('resume'), findsOneWidget);
  });

  testWidgets('runner strength is stored as a session of today', (
    tester,
  ) async {
    await pump(tester, GuidedSource.strength, now: thursday);
    await start(tester);
    final total = state(GuidedSource.strength).session.plan.total;
    await run(tester, total.inSeconds);
    await tester.pumpAndSettle();

    expect(find.text('training done'), findsOneWidget);
    expect(cues.played.last.$1, Cue.finish);
    expect(awake.on, isFalse);
    final stored = sessions.sessions.single;
    expect(stored.kind, SessionKind.strength);
    expect(stored.isCompleted, isTrue);
    expect(find.text('Saved to today.'), findsOneWidget);
    expect(find.text('log'), findsOneWidget);
  });

  testWidgets('a failed save offers a retry', (tester) async {
    await pump(tester, GuidedSource.strength, now: thursday);
    sessions.writeError = StateError('disk full');
    await start(tester);
    await run(
      tester,
      state(GuidedSource.strength).session.plan.total.inSeconds,
    );
    await tester.pumpAndSettle();
    expect(find.text('The training could not be saved.'), findsOneWidget);

    sessions.writeError = null;
    await tester.tap(find.text('try again'));
    await tester.pumpAndSettle();
    expect(sessions.sessions, hasLength(1));
    expect(find.text('The training could not be saved.'), findsNothing);
  });

  testWidgets('the follow-up of a run stores nothing extra', (tester) async {
    await pump(tester, GuidedSource.followUp, now: thursday);
    await start(tester);
    await run(
      tester,
      state(GuidedSource.followUp).session.plan.total.inSeconds,
    );
    await tester.pumpAndSettle();
    expect(find.text('training done'), findsOneWidget);
    expect(sessions.sessions, isEmpty);
  });

  testWidgets('leaving asks first', (tester) async {
    await pump(tester, GuidedSource.routine);
    await start(tester);
    await run(tester, 2);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('finish the training?'), findsOneWidget);
    expect(state(GuidedSource.routine).session.isRunning, isFalse);

    await tester.tap(find.text('keep going'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(state(GuidedSource.routine).session.isRunning, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    expect(find.text('training ended'), findsOneWidget);
  });

  testWidgets('an unknown exercise says so', (tester) async {
    await pump(tester, const GuidedSource.exercise('nope'));
    expect(find.text('there is nothing to train here'), findsOneWidget);
  });

  testWidgets('fits at 200 % text size', (tester) async {
    await pump(
      tester,
      GuidedSource.routine,
      textScale: 2,
      size: const Size(360, 780),
    );
    expect(tester.takeException(), isNull);
    await start(tester);
    await run(tester, 75);
    expect(tester.takeException(), isNull);
  });

  test('the platform channel is optional', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await const PlatformScreenAwake().keepOn(on: true);
  });
}
