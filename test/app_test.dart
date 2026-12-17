import 'package:eisn/app.dart';
import 'package:eisn/core/design/highlight_style_picker.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/number_preview.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/shell/home_shell.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  testWidgets('uses outlined icons and readable labels for every section', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    for (final (icon, label) in [
      (Icons.calendar_today_outlined, 'plan'),
      (Icons.directions_run_outlined, 'run'),
      (Icons.fitness_center_outlined, 'strength'),
      (Icons.bedtime_outlined, 'sleep'),
      (Icons.accessibility_new_outlined, 'body'),
    ]) {
      expect(find.byIcon(icon), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('shows the empty state for sections that ship later', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.directions_run_outlined));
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
    expect(find.byType(HighlightStylePicker), findsOneWidget);

    await tester.tap(find.byIcon(Icons.directions_run_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(NumberPreview), findsNothing);
    expect(find.byType(HighlightStylePicker), findsNothing);
  });

  testWidgets('switches the navigation highlight from the debug selector', (
    tester,
  ) async {
    await tester.pumpWidget(_shell(showNumberPreview: true));
    await tester.pumpAndSettle();

    NavHighlightStyle current() => tester
        .widget<EisnNavigationBar>(find.byType(EisnNavigationBar))
        .highlightStyle;
    expect(current(), NavHighlightStyle.square);

    for (final style in NavHighlightStyle.values.reversed) {
      await tester.ensureVisible(find.text(style.name));
      await tester.tap(find.text(style.name));
      await tester.pumpAndSettle();
      expect(current(), style);
      expect(
        tester.getSize(find.byKey(EisnNavigationBar.highlightKey)),
        Size(style.width, style.height),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides the number preview when disabled', (tester) async {
    await tester.pumpWidget(_shell(showNumberPreview: false));
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(NumberPreview), findsNothing);
    expect(find.byType(HighlightStylePicker), findsNothing);
    expect(
      tester
          .widget<EisnNavigationBar>(find.byType(EisnNavigationBar))
          .highlightStyle,
      NavHighlightStyle.square,
    );
  });
}
