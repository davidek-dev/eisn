import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_screen.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

void main() {
  final friday = DateTime(2026, 12, 18, 9);
  late FakeTrainingSessionRepository sessions;
  late FakeTrainingLogRepository logs;
  late FakeMorningRoutineRepository ticks;

  List<Override> overrides(DateTime now) => [
    planSettingsProvider.overrideWithValue(testPlanSettings),
    trainingSessionRepositoryProvider.overrideWithValue(sessions),
    trainingLogRepositoryProvider.overrideWithValue(logs),
    morningRoutineRepositoryProvider.overrideWithValue(ticks),
    nowProvider.overrideWithValue(now),
  ];

  setUp(() {
    sessions = FakeTrainingSessionRepository();
    logs = FakeTrainingLogRepository();
    ticks = FakeMorningRoutineRepository();
  });

  group('saveGuidedSession', () {
    test('stores one session with its log and ticks the exercises', () async {
      final container = ProviderContainer.test(overrides: overrides(friday));
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      final saved = await model.saveGuidedSession(
        kind: SessionKind.mobility,
        title: routineLogTitle,
        log: const TrainingLog(outcome: LogOutcome.done, feel: 7),
        plannedMinutes: 14,
        completed: {Exercise.catCow, Exercise.plank},
      );

      expect(saved, isTrue);
      final session = sessions.sessions.single;
      expect(session.title, routineLogTitle);
      expect(session.isCompleted, isTrue);
      expect(session.plannedMinutes, 14);
      expect(logs.logs[session.id]?.feel, 7);
      expect(ticks.checked, {Exercise.catCow, Exercise.plank});
      final state = container.read(todayViewModelProvider).value!;
      expect(state.routineSession?.id, session.id);
      expect(state.otherSessions, isEmpty);
    });

    test('doing the routine twice updates the row, it adds none', () async {
      final container = ProviderContainer.test(overrides: overrides(friday));
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      final model = container.read(todayViewModelProvider.notifier);

      for (final feel in [4, 8]) {
        await model.saveGuidedSession(
          kind: SessionKind.mobility,
          title: routineLogTitle,
          log: TrainingLog(outcome: LogOutcome.done, feel: feel),
        );
      }

      expect(sessions.sessions, hasLength(1));
      expect(logs.logs[sessions.sessions.single.id]?.feel, 8);
    });

    test('a failed write reports false', () async {
      final container = ProviderContainer.test(overrides: overrides(friday));
      container.listen(todayViewModelProvider, (_, _) {});
      await container.read(todayViewModelProvider.future);
      logs.writeError = StateError('disk full');

      final saved = await container
          .read(todayViewModelProvider.notifier)
          .saveGuidedSession(
            kind: SessionKind.mobility,
            title: routineLogTitle,
            log: const TrainingLog(outcome: LogOutcome.done),
          );

      expect(saved, isFalse);
    });
  });

  group('today screen', () {
    Future<void> pump(WidgetTester tester, DateTime now) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: overrides(now),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: TodayScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the routine has a start button', (tester) async {
      await pump(tester, friday);
      expect(find.text('start routine'), findsOneWidget);
    });

    testWidgets('a guided routine shows its log under the section', (
      tester,
    ) async {
      sessions.sessions = [
        TrainingSession(
          id: 5,
          scheduledAt: DateTime(2026, 12, 18),
          kind: SessionKind.mobility,
          title: routineLogTitle,
          completedAt: friday,
        ),
      ];
      logs.logs[5] = const TrainingLog(outcome: LogOutcome.done, feel: 6);
      await pump(tester, friday);

      expect(find.text('feel 6 of 10'), findsOneWidget);
      // Not listed a second time as a loose session row: the header only.
      expect(find.text(routineLogTitle), findsOneWidget);
    });

    testWidgets('the follow-up strength of a run has a start button', (
      tester,
    ) async {
      await pump(tester, DateTime(2026, 12, 19, 9));
      expect(find.text('start strength'), findsOneWidget);
    });
  });
}
