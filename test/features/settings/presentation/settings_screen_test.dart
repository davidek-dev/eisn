import 'dart:ui' show SemanticsAction;

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/settings/presentation/settings_screen.dart';
import 'package:eisn/features/settings/presentation/theme_view_model.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../calendar/fake_calendar_gateway.dart';
import '../fake_settings_repository.dart';

/// Hosts the screen the way `EisnApp` does: the theme follows the chosen
/// palette.
class _Host extends ConsumerWidget {
  const _Host();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette =
        ref.watch(themeViewModelProvider).value ?? Palettes.defaultPalette;
    return MaterialApp(
      theme: EisnTheme.light(palette),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsScreen(),
    );
  }
}

Future<FakeSettingsRepository> _pump(
  WidgetTester tester, {
  AccentPalette stored = Palettes.coral,
}) async {
  final repository = FakeSettingsRepository(stored);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(repository),
        ...calendarTestOverrides(),
      ],
      child: const _Host(),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Color _primary(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(SettingsScreen))).colorScheme.primary;

void main() {
  testWidgets('shows the way into the plan setup only when it is wired', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('choose the days you run'), findsNothing);

    var opened = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(),
          ),
          ...calendarTestOverrides(),
        ],
        child: MaterialApp(
          theme: EisnTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(onOpenPlan: () => opened++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('choose the days you run'));

    expect(opened, 1);
  });

  testWidgets('lists all seven themes with the stored one chosen', (
    tester,
  ) async {
    await _pump(tester, stored: Palettes.sea);

    expect(find.byType(EisnRadio<AccentPalette>), findsNWidgets(7));
    for (final name in [
      'coral',
      'spinel',
      'laelia',
      'benzol',
      'sea',
      'olympic',
      'apricot',
    ]) {
      expect(find.text(name), findsOneWidget);
    }
    final radios = tester
        .widgetList<EisnRadio<AccentPalette>>(
          find.byType(EisnRadio<AccentPalette>),
        )
        .toList();
    expect(radios.every((r) => r.groupValue == Palettes.sea), isTrue);
  });

  testWidgets('choosing a theme recolours the screen and stores it', (
    tester,
  ) async {
    final repository = await _pump(tester);
    expect(_primary(tester), Palettes.coral.light.accent);
    await Scrollable.ensureVisible(
      tester.element(find.text('olympic')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('olympic'));
    await tester.pumpAndSettle();

    // The live preview and the whole theme follow at once.
    expect(_primary(tester), Palettes.olympic.light.accent);
    expect(repository.palette, Palettes.olympic);
    final radio = tester.widget<EisnRadio<AccentPalette>>(
      find.byType(EisnRadio<AccentPalette>).first,
    );
    expect(radio.groupValue, Palettes.olympic);
  });

  testWidgets('tapping the colour dots of a row chooses it too', (
    tester,
  ) async {
    final repository = await _pump(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('swatches-apricot')));
    await tester.pumpAndSettle();
    // The row sits under the glass app bar after the scroll; move it clear.
    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('swatches-apricot')));
    await tester.pumpAndSettle();

    expect(repository.palette, Palettes.apricot);
  });

  testWidgets('shows a preview with the three role colours', (tester) async {
    await _pump(tester);

    expect(find.text('preview'), findsOneWidget);
    expect(find.byType(EisnPrimaryButton), findsOneWidget);
    expect(find.byType(EisnLinearProgress), findsOneWidget);
    for (final caption in ['accent', 'secondary', 'tertiary']) {
      expect(find.text(caption), findsOneWidget);
    }
  });

  testWidgets('every option is at least 48 dp and labelled', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    for (final palette in Palettes.all) {
      final option = find.bySemanticsLabel(palette.id);
      expect(option, findsOneWidget, reason: palette.id);
      expect(
        tester.getSize(option).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
        reason: palette.id,
      );
    }
    semantics.dispose();
  });

  testWidgets('the group has no tap action, each row keeps label and tap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    final group = tester.getSemantics(find.bySemanticsLabel('colour themes'));
    expect(group.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    for (final palette in Palettes.all) {
      final data = tester
          .getSemantics(find.bySemanticsLabel(palette.id))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue, reason: palette.id);
    }
    semantics.dispose();
  });

  testWidgets('keeps working at 200 % text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('spinel'), findsOneWidget);
  });

  testWidgets('shows a message when the stored theme cannot be read', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeViewModelProvider.overrideWith(_FailingThemeViewModel.new),
          ...calendarTestOverrides(),
        ],
        child: const _Host(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The setting could not be loaded.'), findsOneWidget);
    expect(find.byType(EisnRadio<AccentPalette>), findsNothing);
  });
}

class _FailingThemeViewModel extends ThemeViewModel {
  @override
  Future<AccentPalette> build() => Future.error(StateError('unreadable'));
}
