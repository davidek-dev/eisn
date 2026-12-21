import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/cues/data/cue_providers.dart';
import 'package:eisn/features/cues/domain/cue.dart';
import 'package:eisn/features/guided/data/guided_providers.dart';
import 'package:eisn/features/guided/domain/guided_target.dart';
import 'package:eisn/features/guided/presentation/guided_screen.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../cues/fake_cue_service.dart';
import '../../plan/fake_training_session_repository.dart';
import '../../plan/test_plan_settings.dart';
import '../../settings/fake_settings_repository.dart';

class _FakeAwake implements ScreenAwake {
  final List<String> calls = [];

  @override
  Future<void> hold() async => calls.add('hold');

  @override
  Future<void> release() async => calls.add('release');
}

void main() {
  // A Friday: rest day with the morning routine, level 3.
  final friday = DateTime(2026, 12, 18, 7);
  late Duration elapsed;
  late FakeCueService cues;
  late _FakeAwake awake;
  late FakeTrainingSessionRepository sessions;
  late FakeTrainingLogRepository logs;
  late FakeMorningRoutineRepository ticks;
  var closed = false;

  Future<void> pump(
    WidgetTester tester, {
    GuidedTarget target = GuidedTarget.morningRoutine,
    DateTime? day,
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    elapsed = Duration.zero;
    closed = false;
    cues = FakeCueService();
    awake = _FakeAwake();
    sessions = FakeTrainingSessionRepository();
    logs = FakeTrainingLogRepository();
    ticks = FakeMorningRoutineRepository();
    final start = day ?? friday;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          planSettingsProvider.overrideWithValue(testPlanSettings),
          trainingSessionRepositoryProvider.overrideWithValue(sessions),
          trainingLogRepositoryProvider.overrideWithValue(logs),
          morningRoutineRepositoryProvider.overrideWithValue(ticks),
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(),
          ),
          cueServiceProvider.overrideWithValue(cues),
          screenAwakeProvider.overrideWithValue(awake),
          nowProvider.overrideWithValue(start),
          guidedClockProvider.overrideWithValue(() => start.add(elapsed)),
        ],
        child: MaterialApp(
          theme: EisnTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: GuidedScreen(target: target, onClose: () => closed = true),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets [seconds] of session time pass, one second at a time, as the
  /// timer would.
  Future<void> pass(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      elapsed += const Duration(seconds: 1);
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pump();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pump();
  }

  /// Skips steps until the lead-in of the first hold is on screen.
  Future<void> toFirstHold(WidgetTester tester) async {
    for (var i = 0; i < 40 && find.text('get ready').evaluate().isEmpty; i++) {
      await tapLabel(tester, 'skip');
    }
    expect(find.text('get ready'), findsOneWidget);
  }

  testWidgets('starts on a start view and begins with the first step', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('morning routine'), findsOneWidget);
    expect(find.text('begin'), findsOneWidget);
    expect(cues.played, isEmpty);

    await tapText(tester, 'begin');

    expect(find.text('cat-cow'), findsOneWidget);
    expect(find.text('10 reps'), findsOneWidget);
    expect(find.text('done'), findsOneWidget);
    expect(find.text('next: world\u2019s greatest stretch'), findsNothing);
    expect(cues.played.map((p) => p.$1), [Cue.run]);
    expect(awake.calls, ['hold']);
  });

  testWidgets('a counted set waits for done, then the next step shows', (
    tester,
  ) async {
    await pump(tester);
    await tapText(tester, 'begin');
    await pass(tester, 60);
    expect(find.text('cat-cow'), findsOneWidget);

    await tapText(tester, 'done');

    expect(find.text('cat-cow'), findsNothing);
    expect(find.text('left side'), findsOneWidget);
    expect(cues.played.map((p) => p.$1), [Cue.run, Cue.run]);
  });

  testWidgets('a hold counts down by itself with a cue at every switch', (
    tester,
  ) async {
    await pump(tester);
    await tapText(tester, 'begin');
    await toFirstHold(tester);
    cues.played.clear();

    expect(find.text('get ready'), findsOneWidget);
    expect(find.text('plank'), findsOneWidget);
    expect(find.bySemanticsLabel('5 seconds left'), findsOneWidget);

    await pass(tester, 5);
    expect(find.text('work'), findsOneWidget);
    expect(find.bySemanticsLabel('30 seconds left'), findsOneWidget);
    expect(cues.played.map((p) => p.$1), [Cue.run]);

    await pass(tester, 30);
    expect(find.text('rest'), findsOneWidget);
    expect(cues.played.map((p) => p.$1), [Cue.run, Cue.walk]);
  });

  testWidgets('pause stops the clock, resume goes on', (tester) async {
    await pump(tester);
    await tapText(tester, 'begin');
    await toFirstHold(tester);

    await pass(tester, 2);
    await tapLabel(tester, 'pause');
    expect(find.text('paused'), findsOneWidget);
    expect(awake.calls.last, 'release');
    elapsed += const Duration(seconds: 60);
    await tester.pump(const Duration(seconds: 60));
    expect(find.bySemanticsLabel('3 seconds left'), findsOneWidget);

    await tapLabel(tester, 'resume');
    expect(awake.calls.last, 'hold');
    await pass(tester, 3);
    expect(find.text('work'), findsOneWidget);
  });

  testWidgets('skip and back are one tap away', (tester) async {
    await pump(tester);
    await tapText(tester, 'begin');

    await tapLabel(tester, 'skip');
    expect(find.text('cat-cow'), findsNothing);

    await tapLabel(tester, 'back');
    expect(find.text('cat-cow'), findsOneWidget);
  });

  testWidgets('ending early shows the summary, saving writes the log', (
    tester,
  ) async {
    await pump(tester);
    await tapText(tester, 'begin');
    await tapText(tester, 'done');
    await pass(tester, 120);

    await tapLabel(tester, 'end session');
    await tester.pumpAndSettle();
    expect(find.text('end the session?'), findsOneWidget);
    await tester.tap(find.widgetWithText(InkWell, 'end session').last);
    await tester.pumpAndSettle();

    expect(find.text('done'), findsWidgets);
    expect(find.bySemanticsLabel('duration, 2, min'), findsOneWidget);
    expect(find.bySemanticsLabel('sets done, 1, of 28'), findsOneWidget);
    expect(find.text('how did it go?'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    final session = sessions.sessions.single;
    expect(session.kind, SessionKind.mobility);
    expect(session.title, 'morning routine');
    expect(session.isCompleted, isTrue);
    final log = logs.logs[session.id]!;
    expect(log.outcome, LogOutcome.done);
    expect(log.durationMinutes, 2);
    // Only the cat-cow was completed in full.
    expect(ticks.checked, {Exercise.catCow});
    expect(awake.calls.last, 'release');
  });

  testWidgets('keeping going in the end dialog resumes the session', (
    tester,
  ) async {
    await pump(tester);
    await tapText(tester, 'begin');
    await tapLabel(tester, 'end session');
    await tester.pumpAndSettle();
    await tester.tap(find.text('keep going'));
    await tester.pumpAndSettle();

    expect(find.text('cat-cow'), findsOneWidget);
    expect(awake.calls.last, 'hold');
  });

  testWidgets('a day without the session says so', (tester) async {
    // Thursday: a run day, no morning routine.
    await pump(tester, day: DateTime(2026, 12, 17, 7));
    expect(find.text('there is nothing to guide today.'), findsOneWidget);
  });

  testWidgets('strength after the run walks through the follow-up', (
    tester,
  ) async {
    // Saturday 19.12.: easy run with runner strength.
    await pump(
      tester,
      target: GuidedTarget.strength,
      day: DateTime(2026, 12, 19, 7),
    );
    expect(find.text('strength'), findsOneWidget);
    await tapText(tester, 'begin');
    expect(find.text('done'), findsOneWidget);
  });

  group('large text and reduced motion', () {
    testWidgets('the running step fits at the largest text size', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await pump(tester, textScale: 2);
      await tapText(tester, 'begin');
      await toFirstHold(tester);
      await pass(tester, 1);
      expect(tester.takeException(), isNull);
      expect(find.byType(GuidedScreen), findsOneWidget);
    });

    testWidgets('reduced motion still counts down', (tester) async {
      await pump(tester, reduceMotion: true);
      await tapText(tester, 'begin');
      await toFirstHold(tester);
      await pass(tester, 2);
      expect(find.bySemanticsLabel('3 seconds left'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
