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
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/month_screen.dart';
import 'package:eisn/features/plan/presentation/selected_day.dart';
import 'package:eisn/features/plan/presentation/today_screen.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

/// Like the database: every day has its own sessions.
class _Sessions extends FakeTrainingSessionRepository {
  @override
  Future<List<TrainingSession>> sessionsOn(DateTime day) => sessionsBetween(
    DateTime(day.year, day.month, day.day),
    DateTime(day.year, day.month, day.day + 1),
  );
}

/// Records the day of every tick.
class _Routine extends FakeMorningRoutineRepository {
  final List<(DateTime, Exercise)> ticks = [];

  @override
  Future<void> setChecked(
    DateTime day,
    Exercise exercise, {
    required bool checked,
  }) async => ticks.add((day, exercise));
}

void main() {
  // Thursday of week 3. Runs on Tue, Wed, Thu, Sat and Sun.
  final now = DateTime(2026, 12, 17, 9);
  final tuesday = PlanDate(2026, 12, 15);
  final saturday = PlanDate(2026, 12, 19);

  late _Sessions sessions;
  late FakeTrainingLogRepository logs;
  late _Routine routine;
  late ProviderContainer container;

  // Not a setUp: the timers of the providers must live in the test's zone.
  void create() {
    sessions = _Sessions();
    logs = FakeTrainingLogRepository();
    routine = _Routine();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        planSettingsProvider.overrideWithValue(testPlanSettings),
        trainingSessionRepositoryProvider.overrideWithValue(sessions),
        trainingLogRepositoryProvider.overrideWithValue(logs),
        morningRoutineRepositoryProvider.overrideWithValue(routine),
        nowProvider.overrideWithValue(now),
      ],
    );
    addTearDown(container.dispose);
  }

  Future<void> pump(
    WidgetTester tester, {
    Widget home = const TodayScreen(),
    double textScale = 1,
    Size size = const Size(412, 2400),
  }) async {
    create();
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
          home: Scaffold(body: home),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder cell(String start) => find.bySemanticsLabel(RegExp('^$start'));

  group('week strip', () {
    testWidgets('shows the week with what is planned and what was left open', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(find.text('week 3'), findsOneWidget);
      expect(cell('tuesday, december 15, run not logged'), findsOneWidget);
      expect(
        cell('thursday, december 17, today, run planned'),
        findsOneWidget,
      );
      expect(
        cell('friday, december 18, morning routine planned'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a past run can be logged, and the strip follows', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      await tester.tap(cell('tuesday, december 15'));
      await tester.pumpAndSettle();

      expect(find.text('tuesday'), findsOneWidget);
      expect(find.text('today'), findsNothing);
      // Only today's run can be started.
      expect(find.text('start run'), findsNothing);

      await tester.tap(find.text('main run'));
      await tester.pumpAndSettle();

      final stored = sessions.sessions.single;
      expect(stored.scheduledAt, DateTime(2026, 12, 15));
      expect(stored.completedAt, DateTime(2026, 12, 15, 9));
      expect(cell('tuesday, december 15, run done'), findsOneWidget);

      await tester.tap(find.text('back to today'));
      await tester.pumpAndSettle();
      expect(find.text('today'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a past run can be skipped', (tester) async {
      await pump(tester);
      await tester.tap(cell('tuesday, december 15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('skip this run'));
      await tester.pumpAndSettle();

      expect(sessions.sessions.single.isCompleted, isFalse);
      expect(logs.logs.values.single.outcome, LogOutcome.skipped);
      expect(find.text('skip this run'), findsNothing);
    });

    testWidgets('a coming day is there to look at only', (tester) async {
      await pump(tester);
      await tester.tap(cell('saturday, december 19'));
      await tester.pumpAndSettle();

      expect(find.textContaining('This is what is planned.'), findsOneWidget);
      expect(find.text('log how it went'), findsNothing);
      expect(find.text('skip this run'), findsNothing);
      await tester.tap(find.byType(EisnSessionRow).first);
      await tester.pumpAndSettle();
      expect(sessions.sessions, isEmpty);
    });

    testWidgets('arrows and swipes move the week, not the day', (tester) async {
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('next week'));
      await tester.pumpAndSettle();
      expect(find.text('week 4'), findsOneWidget);
      expect(find.text('today'), findsOneWidget);

      await tester.fling(find.text('22'), const Offset(200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('week 3'), findsOneWidget);
    });

    testWidgets('fits at 200 % text size', (tester) async {
      await pump(tester, textScale: 2, size: const Size(360, 780));
      expect(tester.takeException(), isNull);
    });
  });

  group('month', () {
    testWidgets('shows every week, moves on and opens a day', (tester) async {
      var back = 0;
      await pump(tester, home: MonthScreen(onBack: () => back++));

      expect(find.text('december 2026'), findsOneWidget);
      // November 30 to January 3: both months have a 1 and a 30.
      expect(find.text('30'), findsNWidgets(2));
      expect(cell('thursday, december 31'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('next month'));
      await tester.pumpAndSettle();
      expect(find.text('january 2027'), findsOneWidget);

      container.listen(selectedDayProvider, (_, _) {});
      await tester.tap(cell('tuesday, january 5'));
      await tester.pumpAndSettle();
      expect(container.read(selectedDayProvider), PlanDate(2027, 1, 5));
      expect(back, 1);
    });

    testWidgets('fits at 200 % text size', (tester) async {
      await pump(
        tester,
        home: MonthScreen(onBack: () {}),
        textScale: 2,
        size: const Size(360, 780),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('view model of any day', () {
    setUp(create);

    test('ticks the routine on the shown day', () async {
      final monday = dayViewModelProvider(PlanDate(2026, 12, 14));
      container.listen(monday, (_, _) {});
      expect(
        (await container.read(monday.future)).relation,
        DayRelation.past,
      );
      await container
          .read(monday.notifier)
          .setExerciseChecked(Exercise.plank, checked: true);
      expect(routine.ticks, [(DateTime(2026, 12, 14), Exercise.plank)]);
    });

    test('ignores writes on a coming day', () async {
      final provider = dayViewModelProvider(saturday);
      container.listen(provider, (_, _) {});
      await container.read(provider.future);
      await container.read(provider.notifier).setRunDone(done: true);
      expect(sessions.sessions, isEmpty);
    });

    test('a run skipped on another day adapts today in place', () async {
      container.listen(todayViewModelProvider, (_, _) {});
      final before = await container.read(todayViewModelProvider.future);
      final past = dayViewModelProvider(tuesday);
      container.listen(past, (_, _) {});
      await container.read(past.future);

      logs.skipped.add(tuesday);
      await container
          .read(past.notifier)
          .saveRunLog(const TrainingLog(outcome: LogOutcome.skipped));
      await pumpEventQueue();

      final after = container.read(todayViewModelProvider).requireValue;
      // The first main run is repeated instead of moving on.
      expect(after.plan.runWalk, isNot(before.plan.runWalk));
    });
  });

  group('logging edge cases (EIS-67)', () {
    setUp(create);

    test('a reload during the write does not store the run twice', () async {
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      sessions.writeGate = Completer<void>();
      final tap = model.setRunDone(done: true);
      final reload = model.refresh();
      await pumpEventQueue();
      sessions.writeGate!.complete();
      await (tap, reload).wait;

      await model.setRunDone(done: false);
      await model.setRunDone(done: true);
      expect(sessions.sessions, hasLength(1));
      expect(
        container.read(todayViewModelProvider).requireValue.isRunDone,
        isTrue,
      );
    });

    test('a tap is stored even when the day is closed before', () async {
      final provider = dayViewModelProvider(tuesday);
      final view = container.listen(provider, (_, _) {});
      await container.read(provider.future);

      sessions.writeGate = Completer<void>();
      final first = container.read(provider.notifier).setRunDone(done: true);
      final second = container.read(provider.notifier).setRunDone(done: false);
      view.close();
      await pumpEventQueue();
      sessions.writeGate!.complete();
      await (first, second).wait;

      expect(sessions.sessions.single.isCompleted, isFalse);
    });

    test('a run on a day that is a rest day now still shows', () async {
      sessions.sessions = [
        TrainingSession(
          id: 1,
          scheduledAt: DateTime(2026, 12, 14),
          kind: SessionKind.run,
          title: 'main run',
          completedAt: DateTime(2026, 12, 14, 9),
        ),
      ];
      final provider = dayViewModelProvider(PlanDate(2026, 12, 14));
      container.listen(provider, (_, _) {});
      final state = await container.read(provider.future);
      expect(state.runLog, isNull);
      expect(state.otherSessions.single.title, 'main run');
    });
  });
}
