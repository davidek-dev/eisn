import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_changes_store.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/plan_changes.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/presentation/calendar_screen.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../home_fakes.dart';
import '../fake_training_session_repository.dart';
import '../test_plan_settings.dart';

void main() {
  final problems = <String>[];
  void noOverflow() => expect(problems, isEmpty);

  late FakePlanChangesRepository changes;
  late List<String> opened;

  // Thursday 17.12.2026, a run day.
  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    changes = FakePlanChangesRepository();
    opened = [];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...homeOverrides(changes: changes),
          // The real provider reads the changes; only the plan is fixed.
          planSettingsProvider.overrideWith(
            (ref) => testPlanSettings.withChanges(
              ref.watch(planChangesStoreProvider).value ?? PlanChanges.none,
            ),
          ),
          nowProvider.overrideWithValue(DateTime(2026, 12, 17, 9)),
          trainingSessionRepositoryProvider.overrideWithValue(
            FakeTrainingSessionRepository(),
          ),
          trainingLogRepositoryProvider.overrideWithValue(
            FakeTrainingLogRepository(),
          ),
          morningRoutineRepositoryProvider.overrideWithValue(
            FakeMorningRoutineRepository(),
          ),
        ],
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
          home: Scaffold(
            body: SafeArea(
              child: CalendarScreen(
                onBack: () => opened.add('back'),
                onOpenDay: () => opened.add('day'),
                onStart: ({required routine}) =>
                    opened.add(routine ? 'routine' : 'run'),
                onOpenRun: (id) => opened.add('run $id'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder day(String name) => find.bySemanticsLabel(RegExp('^$name'));

  testWidgets('opens on today and starts the run', (tester) async {
    await pump(tester);
    expect(find.text('december'), findsOneWidget);
    expect(find.text('today'), findsOneWidget);
    await tester.tap(find.text('start'));
    expect(opened, ['run']);
  });

  testWidgets('moves a training to another day of the week', (tester) async {
    await pump(tester);
    await tester.tap(find.text('move'));
    await tester.pumpAndSettle();
    expect(find.text('move to?'), findsOneWidget);

    // Friday 18.12. is a rest day; next week is no target.
    await tester.tap(day('Friday, December 18'));
    await tester.pumpAndSettle();
    expect(changes.changes.moved, {
      PlanDate(2026, 12, 17): PlanDate(2026, 12, 18),
      PlanDate(2026, 12, 18): PlanDate(2026, 12, 17),
    });
    expect(find.text('fri 18'), findsOneWidget);
    expect(find.textContaining(' x '), findsOneWidget);
  });

  testWidgets('another week is no target for a move', (tester) async {
    await pump(tester);
    await tester.tap(find.text('move'));
    await tester.pumpAndSettle();
    await tester.tap(day('Tuesday, December 22'));
    await tester.pumpAndSettle();
    expect(changes.changes.isEmpty, isTrue);
  });

  testWidgets('makes a coming run shorter and takes it back', (tester) async {
    await pump(tester);
    await tester.tap(day('Saturday, December 19'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('shorter'));
    await tester.pumpAndSettle();
    expect(changes.changes.shorter, {PlanDate(2026, 12, 19)});
    await tester.tap(find.text('as planned'));
    await tester.pumpAndSettle();
    expect(changes.changes.isEmpty, isTrue);
  });

  testWidgets('a failed save takes the change back and says so', (
    tester,
  ) async {
    await pump(tester);
    changes.error = StateError('disk full');
    await tester.tap(day('Saturday, December 19'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('shorter'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('The change could not be saved.'), findsOneWidget);
    expect(find.text('shorter'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('shows other months and the list', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('next month'));
    await tester.pumpAndSettle();
    expect(find.text('jan 2027'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('show as a list'));
    await tester.pumpAndSettle();
    expect(find.text('this week'), findsOneWidget);
    expect(find.text('next week'), findsOneWidget);
  });

  testWidgets('fits at 200 % text size', (tester) async {
    final before = FlutterError.onError;
    FlutterError.onError = (details) =>
        problems.add(details.toDiagnosticsNode().toStringDeep().split('\n').take(60).join('\n'));
    addTearDown(() => FlutterError.onError = before);
    await pump(tester, textScale: 2);
    await tester.pumpAndSettle();
    FlutterError.onError = before;
    noOverflow();
    await tester.tap(find.bySemanticsLabel('show as a list'));
    await tester.pumpAndSettle();
    noOverflow();
  });
}
