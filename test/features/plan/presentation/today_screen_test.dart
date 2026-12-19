import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_screen.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_training_session_repository.dart';

Widget _app(
  TrainingSessionRepository repository,
  DateTime now, {
  DateTime Function()? clock,
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      trainingSessionRepositoryProvider.overrideWithValue(repository),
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

void main() {
  final thursday = DateTime(2026, 12, 17, 9);

  testWidgets('shows the planned sessions with their duration', (tester) async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        TrainingSession(
          id: 1,
          scheduledAt: DateTime(2026, 12, 17, 7),
          kind: SessionKind.run,
          title: 'easy run',
          plannedMinutes: 40,
        ),
      ],
    );

    await tester.pumpWidget(_app(repository, thursday));
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.text('thursday, december 17'), findsOneWidget);
    expect(find.text('easy run'), findsOneWidget);
    expect(find.text('40 min'), findsOneWidget);
    expect(find.text('rest day'), findsNothing);
  });

  testWidgets('shows the rest day on friday', (tester) async {
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(), DateTime(2026, 12, 18)),
    );
    await tester.pumpAndSettle();

    expect(find.text('rest day'), findsOneWidget);
  });

  testWidgets('shows a progress indicator while loading', (tester) async {
    await tester.pumpWidget(_app(FakeTrainingSessionRepository(), thursday));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.bySemanticsLabel("loading today's sessions"), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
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
