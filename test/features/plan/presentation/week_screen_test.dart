import 'dart:async';

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_settings.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/domain/week_plan.dart';
import 'package:eisn/features/plan/presentation/week_screen.dart';
import 'package:eisn/features/plan/presentation/week_view_model.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

Widget _app(
  TrainingSessionRepository repository, {
  VoidCallback? onBack,
  double textScale = 1,
  PlanSettings? settings,
  TrainingLogRepository? logs,
  DateTime? now,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      planSettingsProvider.overrideWithValue(settings ?? testPlanSettings),
      trainingSessionRepositoryProvider.overrideWithValue(repository),
      trainingLogRepositoryProvider.overrideWithValue(
        logs ?? FakeTrainingLogRepository(),
      ),
      nowProvider.overrideWithValue(now ?? DateTime(2026, 12, 17, 9)),
      ...overrides,
    ],
    child: MaterialApp(
      theme: EisnTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: WeekScreen(onBack: onBack)),
    ),
  );
}

void main() {
  testWidgets('shows week 3 with seven days, volume and the focus', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeTrainingSessionRepository()));
    await tester.pumpAndSettle();

    expect(find.text('week 3'), findsOneWidget);
    expect(find.text('december 14 to december 20'), findsOneWidget);
    expect(find.byType(EisnSessionRow), findsNWidgets(7));
    expect(find.text('mon, dec 14'), findsOneWidget);
    expect(find.text('sun, dec 20'), findsOneWidget);
    expect(find.textContaining('main run, 39 min'), findsWidgets);
    expect(find.textContaining('easy run'), findsWidgets);
    // Monday is before the plan start, Friday is a rest day.
    expect(find.textContaining('no run planned yet'), findsOneWidget);
    expect(find.textContaining('rest day'), findsOneWidget);
    expect(find.text('focus'), findsOneWidget);
    expect(
      find.text('build: progress the run/walk plan step by step'),
      findsOneWidget,
    );
    expect(find.text('deload'), findsNothing);
    expect(find.text('0'), findsOneWidget);
    expect(find.textContaining('of '), findsOneWidget);
    // Today is marked.
    expect(find.text('today'), findsOneWidget);
  });

  testWidgets('a done run is shown as done and counted', (tester) async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        TrainingSession(
          id: 1,
          scheduledAt: DateTime(2026, 12, 15, 7),
          kind: SessionKind.run,
          title: 'main run',
          plannedMinutes: 39,
          completedAt: DateTime(2026, 12, 15, 8),
        ),
      ],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('39'), findsOneWidget);
    final done = tester
        .widgetList<EisnSessionRow>(find.byType(EisnSessionRow))
        .where((r) => r.state == EisnSessionState.done);
    expect(done, hasLength(1));
    expect(done.single.title, 'tue, dec 15');
  });

  testWidgets('week 4 is scheduled as deload but not lighter: no badge', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeTrainingSessionRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('next week'));
    await tester.pumpAndSettle();

    expect(find.text('week 4'), findsOneWidget);
    expect(find.text('deload'), findsNothing);
    expect(find.text('deload: less volume to recover'), findsNothing);
    expect(
      find.text('build: progress the run/walk plan step by step'),
      findsOneWidget,
    );
    expect(find.text('today'), findsNothing);

    await tester.tap(find.text('previous week'));
    await tester.pumpAndSettle();
    expect(find.text('week 3'), findsOneWidget);
  });

  testWidgets('a lighter deload week shows the badge and its focus', (
    tester,
  ) async {
    // The plan has no lighter week 4, so the week is built directly: the
    // runs of week 3 with a heavier week before.
    final base = weekPlanFor(PlanDate(2026, 12, 17), testPlanSettings);
    final lighter = WeekPlan(
      monday: PlanDate(2026, 12, 21),
      weekIndex: 4,
      days: base.days,
      previousPlannedMinutes: base.plannedMinutes + 100,
    );
    await tester.pumpWidget(
      _app(
        FakeTrainingSessionRepository(),
        overrides: [
          weekViewModelProvider(1).overrideWithBuild(
            (ref, notifier) => WeekState(
              today: PlanDate(2026, 12, 17),
              week: lighter,
              sessions: const [],
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('deload'), findsNothing);

    await tester.tap(find.text('next week'));
    await tester.pumpAndSettle();

    expect(find.text('week 4'), findsOneWidget);
    expect(find.text('deload'), findsOneWidget);
    expect(find.text('deload: less volume to recover'), findsOneWidget);
  });

  testWidgets('a week where the plan ends mid-week has no deload label', (
    tester,
  ) async {
    // Week 5 starts on Monday 28.12.: the last runs, then ended days.
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(), now: DateTime(2026, 12, 29, 9)),
    );
    await tester.pumpAndSettle();

    expect(find.text('week 5'), findsOneWidget);
    expect(find.textContaining('main run'), findsWidgets);
    expect(find.text('deload'), findsNothing);
    expect(find.text('taper: reduced volume towards the finish'), findsNothing);
  });

  testWidgets('joins the parts of a day with the string from the l10n file', (
    tester,
  ) async {
    final repository = FakeTrainingSessionRepository(
      sessions: [
        TrainingSession(
          id: 1,
          scheduledAt: DateTime(2026, 12, 16, 18),
          kind: SessionKind.strength,
          title: 'strength a',
          plannedMinutes: 40,
        ),
      ],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.textContaining(' / strength a, 40 min'), findsOneWidget);
  });

  testWidgets('the title announces itself as a live region', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(FakeTrainingSessionRepository()));
    await tester.pumpAndSettle();

    // The title is merged with the text around it, so check the flag on
    // the node that carries it.
    final node = tester.getSemantics(find.text('week 3'));
    expect(node.label, startsWith('week 3'));
    expect(node.toString(), contains('isLiveRegion'));
    expect(node.toString(), contains('isHeader'));
    handle.dispose();
  });

  testWidgets('the old week is hidden from screen readers while loading', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final repository = FakeTrainingSessionRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    repository.gate = Completer<void>();
    await tester.tap(find.text('next week'));
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp('week 3')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('loading the week')), findsOneWidget);

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('week 4')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a failed reload shows the error, not the old week', (
    tester,
  ) async {
    final repository = FakeTrainingSessionRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('week 3'), findsOneWidget);

    repository.error = StateError('db');
    await tester.tap(find.text('next week'));
    await tester.pumpAndSettle();

    expect(find.text('could not load the week'), findsOneWidget);
    expect(find.byType(EisnSessionRow), findsNothing);
    expect(find.text('next week'), findsOneWidget);
  });

  testWidgets('the navigation stays and the old week shows while loading', (
    tester,
  ) async {
    final repository = FakeTrainingSessionRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    repository.gate = Completer<void>();
    await tester.tap(find.text('next week'));
    await tester.pump();

    expect(find.text('week 3'), findsOneWidget);
    expect(find.text('next week'), findsOneWidget);
    expect(find.byType(EisnSkeleton), findsNothing);

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('week 4'), findsOneWidget);
  });

  testWidgets('the navigation stays when a week fails to load', (tester) async {
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(error: StateError('db'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('could not load the week'), findsOneWidget);
    expect(find.text('previous week'), findsOneWidget);
    expect(find.text('next week'), findsOneWidget);
  });

  testWidgets('a week before the plan has no focus line', (tester) async {
    await tester.pumpWidget(_app(FakeTrainingSessionRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('previous week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('previous week'));
    await tester.pumpAndSettle();

    expect(find.text('week 1'), findsOneWidget);
    expect(find.text('focus'), findsNothing);
  });

  testWidgets('shows placeholders while loading', (tester) async {
    final repository = FakeTrainingSessionRepository()
      ..gate = Completer<void>();
    await tester.pumpWidget(_app(repository));
    await tester.pump();

    expect(find.byType(EisnSkeleton), findsWidgets);
    expect(find.byType(EisnSessionRow), findsNothing);

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(EisnSessionRow), findsNWidgets(7));
  });

  testWidgets('shows a message when loading fails', (tester) async {
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(error: StateError('db'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('could not load the week'), findsOneWidget);
    expect(find.byType(EisnSessionRow), findsNothing);
  });

  testWidgets('the back button calls onBack', (tester) async {
    var back = 0;
    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(), onBack: () => back++),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('back to today'));
    expect(back, 1);
  });

  testWidgets('does not overflow at 200 % text on a phone', (tester) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(FakeTrainingSessionRepository(), textScale: 2),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('previous week'), findsOneWidget);
    expect(find.text('next week'), findsOneWidget);
  });
}
