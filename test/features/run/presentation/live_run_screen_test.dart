import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/platform/lock_screen.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/cues/data/cue_providers.dart';
import 'package:eisn/features/cues/domain/cue.dart';
import 'package:eisn/features/goals/data/goals_provider.dart';
import 'package:eisn/features/goals/domain/goal.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:eisn/features/run/data/location_access.dart';
import 'package:eisn/features/run/data/run_providers.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/data/run_tracker.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_draft.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:eisn/features/run/presentation/live_run_screen.dart';
import 'package:eisn/features/run/presentation/live_run_view_model.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../cues/fake_cue_service.dart';
import '../../home_fakes.dart';
import '../../plan/fake_training_session_repository.dart';
import '../../plan/test_plan_settings.dart';
import '../../settings/fake_settings_repository.dart';
import '../fakes.dart';

/// A run repository that keeps what it is given, so no database is needed.
class _FakeRunRepository implements RunRepository {
  final List<(RunSession, int?)> saved = [];
  bool fail = false;

  @override
  Future<int> saveFinished(RunSession session, {int? trainingSessionId}) async {
    if (fail) throw StateError('disk full');
    saved.add((session, trainingSessionId));
    return saved.length;
  }

  /// The parts of the running recording, in order.
  final List<String> parts = [];

  @override
  Future<void> clearDraft() async => parts.clear();

  @override
  Future<void> saveDraftPart(int seq, String payload) async =>
      parts.add(payload);

  @override
  Future<RunSummary?> run(int id) async {
    final (session, sessionId) = saved[id - 1];
    return RunSummary(
      id: id,
      trainingSessionId: sessionId,
      startedAt: session.startedAt!,
      finishedAt: session.finishedAt!,
      movingTime: session.movingTimeAt(session.finishedAt!),
      distanceMeters: session.distanceMeters,
      hasRoute: true,
      plan: session.plan,
    );
  }

  @override
  Future<List<PositionFix>> route(int id) async => saved[id - 1].$1.route;

  @override
  Future<List<RunSummary>> runs() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Remembers whether the app may show above the lock screen.
class _FakeLockScreen implements LockScreen {
  final List<bool> calls = [];

  @override
  Future<void> showApp({required bool on}) async => calls.add(on);
}

void main() {
  // Thursday 17.12.2026: a main run with a warm-up walk first.
  final morning = DateTime(2026, 12, 17, 9);
  late DateTime wall;
  late FakePositionSource source;
  late FakeCueService cues;
  late _FakeRunRepository runs;
  late _FakeLockScreen lock;
  late FakeTrainingSessionRepository sessions;
  late FakeLocationAccess access;
  List<GoalProgress> goals = const [];
  late ProviderContainer container;

  // Invented fixes: 4.4 m north per second, nowhere near a real place.
  PositionFix fixAt(int second) => PositionFix(
    latitude: 10 + second * 0.00004,
    longitude: 20,
    time: morning.add(Duration(seconds: second)),
    accuracyMeters: 3,
  );

  /// Lets the real async work of a finish (stream cancel) complete.
  Future<void> settleSave(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    // A tall phone, so the whole run screen is built.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    wall = morning;
    addTearDown(() => goals = const []);
    source = FakePositionSource();
    cues = FakeCueService();
    runs = _FakeRunRepository();
    lock = _FakeLockScreen();
    sessions = FakeTrainingSessionRepository();
    access = FakeLocationAccess(LocationAccessStatus.granted);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        planSettingsProvider.overrideWithValue(testPlanSettings),
        trainingSessionRepositoryProvider.overrideWithValue(sessions),
        trainingLogRepositoryProvider.overrideWithValue(
          FakeTrainingLogRepository(),
        ),
        morningRoutineRepositoryProvider.overrideWithValue(
          FakeMorningRoutineRepository(),
        ),
        nowProvider.overrideWithValue(morning),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
        cueServiceProvider.overrideWithValue(cues),
        lockScreenProvider.overrideWithValue(lock),
        seenGoalsRepositoryProvider.overrideWithValue(
          FakeSeenGoalsRepository(),
        ),
        goalsProvider.overrideWith((ref) async => goals),
        locationAccessProvider.overrideWithValue(access),
        runRepositoryProvider.overrideWithValue(runs),
        runTrackerFactoryProvider.overrideWithValue(
          ({required notification, plan}) => RunTracker(
            source: source,
            repository: runs,
            plan: plan,
            clock: () => wall,
          ),
        ),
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
          home: const LiveRunScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Moves the shared clock and lets the tracker tick, one second at a time.
  Future<void> run(WidgetTester tester, int seconds, {int from = 0}) async {
    for (var i = 1; i <= seconds; i++) {
      wall = wall.add(const Duration(seconds: 1));
      source.emit(fixAt(from + i));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  LiveRunState state() => container.read(liveRunViewModelProvider);

  Future<void> start(WidgetTester tester) async {
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
    // Three, two, one.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('ready: shows the plan and starts the run', (tester) async {
    await pump(tester);
    expect(find.text('start'), findsOneWidget);
    expect(source.listening, isFalse);

    await start(tester);

    expect(source.listening, isTrue);
    expect(state().stage, LiveRunStage.active);
    expect(find.text('pause'), findsOneWidget);
    expect(find.text('finish'), findsOneWidget);
    // The warm-up walk starts: its cue sounds at once.
    expect(cues.played.map((p) => p.$1), [
      ...List.filled(3, Cue.count),
      Cue.walk,
    ]);
    expect(lock.calls, [true]);
  });

  testWidgets('does not start without the location permission', (tester) async {
    await pump(tester);
    access.current = LocationAccessStatus.deniedForever;
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
    // The explanation dialog opens; leave it.
    await tester.tap(find.text('not now'));
    await tester.pumpAndSettle();

    expect(state().stage, LiveRunStage.ready);
    expect(source.listening, isFalse);
  });

  testWidgets('shows distance, moving time and the current block', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    await run(tester, 20);

    // The ring shows what is left of the warm-up walk.
    expect(find.text('4:40'), findsOneWidget);
    expect(state().session.distanceMeters, greaterThan(40));
    expect(find.text('0.08'), findsOneWidget);
    expect(find.text('walk'), findsWidgets);
    expect(find.textContaining('next: run'), findsOneWidget);
  });

  testWidgets('plays a cue when the run block starts', (tester) async {
    await pump(tester);
    await start(tester);
    final warmUp = state().session.plan.segments.first.duration.inSeconds;

    await run(tester, warmUp + 1);

    expect(cues.played.skip(3).map((p) => p.$1), [Cue.walk, Cue.run]);
    expect(find.text('run'), findsWidgets);
  });

  testWidgets('a position error shows a warning and repeats no cue', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    await run(tester, 3);
    source.fail(StateError('location off'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No location signal'), findsOneWidget);
    expect(cues.played.skip(3), hasLength(1));
  });

  testWidgets('pause and resume', (tester) async {
    await pump(tester);
    await start(tester);
    await run(tester, 5);

    await tester.tap(find.text('pause'));
    await tester.pump();
    expect(state().isPaused, isTrue);
    expect(find.text('paused'), findsOneWidget);
    expect(find.text('resume'), findsOneWidget);

    await tester.tap(find.text('resume'));
    await tester.pump();
    expect(state().isPaused, isFalse);
    expect(find.text('pause'), findsOneWidget);
  });

  testWidgets('finish asks first, then stores the run in the log', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    await run(tester, 12);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    expect(find.text('finish the run?'), findsOneWidget);

    // Keep going closes the dialog and changes nothing.
    await tester.tap(find.text('keep going'));
    await tester.pumpAndSettle();
    expect(state().stage, LiveRunStage.active);
    expect(runs.saved, isEmpty);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('finish')),
    );
    await tester.pumpAndSettle();

    await settleSave(tester);
    expect(state().stage, LiveRunStage.finished);
    // Stored once, linked to today's run in the training log, and the
    // finish cue sounded.
    expect(runs.saved, hasLength(1));
    final logged = sessions.sessions.where((s) => s.kind == SessionKind.run);
    expect(logged, hasLength(1));
    expect(logged.single.isCompleted, isTrue);
    expect(runs.saved.single.$2, logged.single.id);
    expect(cues.played.last.$1, Cue.finish);
    // The location service is stopped.
    expect(source.listening, isFalse);
    // The summary does not show on a locked phone.
    expect(lock.calls.first, isTrue);
    expect(lock.calls.last, isFalse);

    // How it felt goes into the training log.
    await tester.tap(find.text('how was it?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(
      container
          .read(todayViewModelProvider)
          .value
          ?.runLogEntry
          ?.feel,
      7,
    );
  });

  testWidgets('pain leads to the figure and is stored with its place', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    await run(tester, 12);
    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('finish')),
    );
    await settleSave(tester);
    await tester.tap(find.text('how was it?'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('a little'));
    await tester.pump();
    await tester.tap(find.text('where?'));
    await tester.pumpAndSettle();
    expect(find.text('knee'), findsOneWidget);
    expect(find.text('stop, walk tomorrow'), findsOneWidget);
    // One sharp point on the bone always means pause.
    await tester.tap(find.text('one sharp point on the bone'));
    await tester.pumpAndSettle();
    expect(find.text('pause, see a doctor'), findsOneWidget);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    final log = container.read(todayViewModelProvider).value?.runLogEntry;
    expect(log?.pain, PainLevel.red);
    expect(log?.note, 'right knee, 3 of 10');
  });

  testWidgets('a new goal plays before leaving, then once more never', (
    tester,
  ) async {
    goals = const [
      GoalProgress(Goal.runs, 10),
      GoalProgress(Goal.firstRun, 1),
    ];
    await pump(tester);
    await start(tester);
    await run(tester, 12);
    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('finish')),
    );
    await settleSave(tester);
    await tester.tap(find.text('how was it?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(find.text('10 runs'), findsOneWidget);
    await tester.tap(find.text('one more'));
    await tester.pumpAndSettle();
    expect(find.text('first run'), findsOneWidget);
    await tester.tap(find.text('done'));
    await tester.pumpAndSettle();
    expect(await container.read(seenGoalsRepositoryProvider).load(), {
      'firstRun.kupfr',
      'runs.kupfr',
    });
  });

  testWidgets('the countdown can be stopped', (tester) async {
    await pump(tester);
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('wait'));
    await tester.pump(const Duration(seconds: 5));

    expect(state().stage, LiveRunStage.ready);
    expect(source.listening, isFalse);
  });

  testWidgets('the recording is written to the device on the way', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    await run(tester, 12);
    final draft = RunDraft.join(runs.parts);
    expect(draft, isNotNull);
    expect(draft!.distanceMeters, greaterThan(20));
    expect(draft.route, isNotEmpty);
  });

  testWidgets('a run without distance is stored but not logged as done', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    await run(tester, 2);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('finish')),
    );
    await settleSave(tester);

    expect(runs.saved, hasLength(1));
    expect(runs.saved.single.$2, isNull);
    expect(sessions.sessions, isEmpty);
  });

  testWidgets('a failed save offers a retry and keeps the run', (tester) async {
    await pump(tester);
    await start(tester);
    await run(tester, 8);
    runs.fail = true;

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('finish')),
    );
    await tester.pumpAndSettle();

    await settleSave(tester);
    expect(find.text('The run could not be saved.'), findsOneWidget);
    expect(runs.saved, isEmpty);

    runs.fail = false;
    await tester.tap(find.text('try again'));
    await settleSave(tester);

    expect(runs.saved, hasLength(1));
    expect(find.text('The run could not be saved.'), findsNothing);
  });

  testWidgets('leaving while the run is going is blocked', (tester) async {
    await pump(tester);
    await start(tester);
    await run(tester, 3);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(
      find.text('Finish the run before you leave this screen.'),
      findsOneWidget,
    );
    expect(state().stage, LiveRunStage.active);
  });

  testWidgets('fits at the largest font size and meets the tap targets', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, textScale: 2);
    await start(tester);
    await run(tester, 5);

    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
