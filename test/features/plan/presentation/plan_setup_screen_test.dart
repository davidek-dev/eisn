import 'dart:ui' show Tristate;

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/plan_setup_repository.dart';
import 'package:eisn/features/plan/data/plan_setup_store.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';
import 'package:eisn/features/plan/presentation/plan_setup_screen.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_plan_setup_repository.dart';

/// The start button is below the choices, so the list has to scroll to it.
Future<void> _scrollToStart(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('start plan'), 200);
  await tester.pumpAndSettle();
}

Future<({FakePlanSetupRepository repository, List<String> done})> _pump(
  WidgetTester tester, {
  FakePlanSetupRepository? repository,
  double textScale = 1,
}) async {
  final repo = repository ?? FakePlanSetupRepository();
  final done = <String>[];
  final container = ProviderContainer.test(
    overrides: [
      planSetupRepositoryProvider.overrideWithValue(repo),
      nowProvider.overrideWithValue(DateTime(2026, 12, 21, 9)),
    ],
  );
  // The startup loads the stored plan before the first screen.
  await tester.runAsync(() => container.read(planSetupStoreProvider.future));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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
        home: PlanSetupScreen(onDone: () => done.add('done')),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (repository: repo, done: done);
}

Finder _day(int weekday) => find.byKey(ValueKey('run-day-$weekday'));

bool _selected(WidgetTester tester, int weekday) =>
    tester.widget<EisnChip>(_day(weekday)).selected;

void main() {
  testWidgets('shows seven weekdays with the current run days picked', (
    tester,
  ) async {
    await _pump(tester);

    for (final name in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(
      [for (var d = 1; d <= 7; d++) _selected(tester, d)],
      [false, true, true, true, false, true, true],
    );
    expect(find.text('5 run days a week'), findsOneWidget);
  });

  testWidgets('picking a weekday updates the chips and the summary', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(_day(DateTime.friday));
    await tester.pumpAndSettle();
    expect(_selected(tester, DateTime.friday), isTrue);
    expect(find.text('6 run days a week'), findsOneWidget);

    await tester.tap(_day(DateTime.tuesday));
    await tester.tap(_day(DateTime.wednesday));
    await tester.pumpAndSettle();
    expect(find.text('4 run days a week'), findsOneWidget);
  });

  testWidgets('one run day reads in the singular, none disables the start', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: FakePlanSetupRepository(
        PlanSetup(
          runDays: {DateTime.monday},
          runWalkStart: PlanDate(2026, 12, 1),
        ),
      ),
    );
    expect(find.text('1 run day a week'), findsOneWidget);

    await tester.tap(_day(DateTime.monday));
    await tester.pumpAndSettle();

    expect(find.text('no run days'), findsOneWidget);
    await _scrollToStart(tester);
    expect(
      tester
          .widget<EisnPrimaryButton>(find.byType(EisnPrimaryButton))
          .onPressed,
      isNull,
    );
  });

  testWidgets('start asks first, and cancel stores nothing', (tester) async {
    final (:repository, :done) = await _pump(tester);

    await _scrollToStart(tester);
    await tester.tap(find.text('start plan'));
    await tester.pumpAndSettle();
    expect(find.text('start the plan again?'), findsOneWidget);

    await tester.tap(find.text('cancel'));
    await tester.pumpAndSettle();

    expect(repository.stored, isNull);
    expect(done, isEmpty);
  });

  testWidgets('confirming stores the plan from today and leaves the screen', (
    tester,
  ) async {
    final (:repository, :done) = await _pump(tester);
    await tester.tap(_day(DateTime.monday));
    await tester.pumpAndSettle();

    await _scrollToStart(tester);
    await tester.tap(find.text('start plan'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(EisnDialog),
        matching: find.text('start plan'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      repository.stored,
      PlanSetup(
        runDays: {1, 2, 3, 4, 6, 7},
        runWalkStart: PlanDate(2026, 12, 21),
        endDate: PlanDate(2027, 7, 4),
      ),
    );
    expect(done, ['done']);
  });

  testWidgets('a failed save shows a message and stays on the screen', (
    tester,
  ) async {
    final (:repository, :done) = await _pump(
      tester,
      repository: FakePlanSetupRepository()..failSaving = true,
    );

    await _scrollToStart(tester);
    await tester.tap(find.text('start plan'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(EisnDialog),
        matching: find.text('start plan'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('The plan could not be saved. Try again.'),
      findsOneWidget,
    );
    expect(done, isEmpty);
    expect(repository.stored, isNull);
  });

  testWidgets('shows the distances and the shortest plan for 5 km', (
    tester,
  ) async {
    await _pump(tester);

    for (final name in ['5 km', '10 km', 'half marathon', 'marathon']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    await tester.scrollUntilVisible(find.text('25 weeks'), 200);
    expect(find.text('25 weeks'), findsOneWidget);
    expect(find.textContaining('Suggested 25 to 50 weeks'), findsOneWidget);
    expect(find.text('The plan ends on Sun, Jun 13, 2027.'), findsOneWidget);
  });

  testWidgets('a longer distance needs more weeks', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('distance-tenKm')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.textContaining('Suggested'), 200);
    expect(find.textContaining('Suggested 25 to 50 weeks'), findsNothing);
    expect(find.textContaining('Suggested'), findsOneWidget);
  });

  testWidgets('a target date has to be picked before the start', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('target date'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('choose date'), 200);
    expect(find.text('choose date'), findsOneWidget);
    await _scrollToStart(tester);

    expect(
      tester
          .widget<EisnPrimaryButton>(find.byType(EisnPrimaryButton))
          .onPressed,
      isNull,
    );
  });

  testWidgets('weekday chips are labelled, selectable and 48 dp high', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    final tuesday = tester.getSemantics(find.bySemanticsLabel('tue'));
    expect(tuesday.flagsCollection.isSelected, Tristate.isTrue);
    for (var d = 1; d <= 7; d++) {
      expect(
        tester.getSize(_day(d)).height,
        greaterThanOrEqualTo(48),
        reason: 'day $d',
      );
    }
    semantics.dispose();
  });

  testWidgets('lays out without overflow at 200 % text', (tester) async {
    await _pump(tester, textScale: 2);

    await tester.scrollUntilVisible(find.text('start plan'), 100);
    expect(tester.takeException(), isNull);
    expect(find.text('start plan'), findsOneWidget);
  });
}
