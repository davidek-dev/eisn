import 'package:eisn/app.dart';
import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/number_preview.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/palette_choice.dart';
import 'package:eisn/core/design/palette_picker.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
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

Finder _icon(EisnIconData icon) =>
    find.byWidgetPredicate((w) => w is EisnIcon && w.icon == icon);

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
      (EisnIcons.plan, 'plan'),
      (EisnIcons.run, 'run'),
      (EisnIcons.strength, 'strength'),
      (EisnIcons.sleep, 'sleep'),
      (EisnIcons.body, 'body'),
    ]) {
      expect(_icon(icon), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('shows the empty state for sections that ship later', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(_icon(EisnIcons.run));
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
    expect(find.byType(PalettePicker), findsOneWidget);

    await tester.tap(_icon(EisnIcons.run));
    await tester.pumpAndSettle();

    expect(find.byType(NumberPreview), findsNothing);
    expect(find.byType(PalettePicker), findsNothing);
  });

  testWidgets('hides the number preview when disabled', (tester) async {
    await tester.pumpWidget(_shell(showNumberPreview: false));
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(NumberPreview), findsNothing);
    expect(find.byType(PalettePicker), findsNothing);
  });

  testWidgets('draws the app in the current palette by default', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(HomeShell));
    expect(Theme.of(context).colorScheme.primary, EisnColors.accent);
  });

  testWidgets('redraws the whole app in the chosen palette', (tester) async {
    final container = ProviderContainer.test(
      overrides: [
        trainingSessionRepositoryProvider.overrideWithValue(
          FakeTrainingSessionRepository(),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const EisnApp()),
    );
    await tester.pumpAndSettle();

    container.read(paletteChoiceProvider.notifier).select(Palettes.lagoon);
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(HomeShell));
    final theme = Theme.of(context);
    expect(theme.colorScheme.primary, Palettes.lagoon.accent(theme.brightness));
  });

  testWidgets('lets the plan content scroll behind the floating bar', (
    tester,
  ) async {
    await tester.pumpWidget(_shell(showNumberPreview: true));
    await tester.pumpAndSettle();

    expect(tester.widget<Scaffold>(find.byType(Scaffold)).extendBody, isTrue);
    final bar = tester.getRect(find.byType(EisnNavigationBar));
    final content = tester.getRect(find.byType(SingleChildScrollView));
    expect(content.bottom, greaterThanOrEqualTo(bar.bottom));
  });
}
