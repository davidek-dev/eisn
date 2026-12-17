import 'package:eisn/app.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/number_preview.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/shell/home_shell.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'features/plan/fake_training_session_repository.dart';

Widget _app() => ProviderScope(
  overrides: [
    trainingSessionRepositoryProvider.overrideWithValue(
      FakeTrainingSessionRepository(),
    ),
  ],
  child: const EisnApp(),
);

Widget _shell({required bool showNumberPreview}) => ProviderScope(
  overrides: [
    trainingSessionRepositoryProvider.overrideWithValue(
      FakeTrainingSessionRepository(),
    ),
  ],
  child: MaterialApp(
    theme: EisnTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: HomeShell(showNumberPreview: showNumberPreview),
  ),
);

void main() {
  testWidgets('starts on the today view', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(EisnNavigationBar), findsOneWidget);
  });

  testWidgets('uses thin line icons and readable labels for every section', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    for (final (icon, label) in [
      (PhosphorIconsLight.calendarBlank, 'plan'),
      (PhosphorIconsLight.personSimpleRun, 'run'),
      (PhosphorIconsLight.barbell, 'strength'),
      (PhosphorIconsLight.moon, 'sleep'),
      (PhosphorIconsLight.personSimple, 'body'),
    ]) {
      expect(find.byIcon(icon), findsOneWidget);
      expect(icon.fontFamily, 'PhosphorLight');
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('shows the empty state for sections that ship later', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(PhosphorIconsLight.personSimpleRun));
    await tester.pumpAndSettle();

    expect(find.text('coming in v0.3'), findsOneWidget);
  });

  testWidgets('shows the number preview on the plan tab when enabled', (
    tester,
  ) async {
    await tester.pumpWidget(_shell(showNumberPreview: true));
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(NumberPreview), findsOneWidget);

    await tester.tap(find.byIcon(PhosphorIconsLight.personSimpleRun));
    await tester.pumpAndSettle();

    expect(find.byType(NumberPreview), findsNothing);
  });

  testWidgets('hides the number preview when disabled', (tester) async {
    await tester.pumpWidget(_shell(showNumberPreview: false));
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(NumberPreview), findsNothing);
  });
}
