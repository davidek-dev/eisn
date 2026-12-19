import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/palette_choice.dart';
import 'package:eisn/core/design/palette_picker.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/wordmark.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The picker in an app themed from [paletteChoiceProvider], like EisnApp.
class _Host extends ConsumerWidget {
  const _Host({required this.brightness});

  final Brightness brightness;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(paletteChoiceProvider);
    return MaterialApp(
      theme: brightness == Brightness.dark
          ? EisnTheme.dark(palette: palette)
          : EisnTheme.light(palette: palette),
      home: const Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [Wordmark(), PalettePicker()]),
        ),
      ),
    );
  }
}

Color _primary(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(PalettePicker))).colorScheme.primary;

void main() {
  group('PaletteChoice', () {
    test('starts on the current palette and selects others', () {
      final container = ProviderContainer.test();
      expect(container.read(paletteChoiceProvider), Palettes.current);

      container.read(paletteChoiceProvider.notifier).select(Palettes.sea);
      expect(container.read(paletteChoiceProvider), Palettes.sea);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('redraws the app in the tapped palette, ${brightness.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(child: _Host(brightness: brightness)),
      );
      expect(_primary(tester), Palettes.current.accent(brightness));

      for (final palette in Palettes.candidates) {
        await tester.ensureVisible(find.byKey(PalettePicker.rowKey(palette)));
        await tester.tap(find.byKey(PalettePicker.rowKey(palette)));
        await tester.pumpAndSettle();
        expect(_primary(tester), palette.accent(brightness));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows names, combinations, hex values and ratios', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: _Host(brightness: Brightness.dark)),
    );

    for (final palette in Palettes.candidates) {
      expect(
        find.text('${palette.name}  wada ${palette.combination}'),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(PalettePicker.rowKey(Palettes.current)),
        matching: find.text('current'),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'secondary dark: dusky green #48897e from #004f46  '
        '${RoleContrast.of(const Color(0xFF48897E), Brightness.dark).toStringAsFixed(2)}',
      ),
      findsOneWidget,
    );
    expect(find.text('dark: apricot orange #f68c50'), findsOneWidget);
    expect(find.text('light: brick red #a84222'), findsOneWidget);
    expect(find.text('with: vandyke brown #4b3317'), findsOneWidget);
    expect(find.text('with: light porcelain green #00908a'), findsOneWidget);

    final apricot = PaletteContrast.of(Palettes.apricot, Brightness.dark);
    expect(
      find.textContaining('dark  ${apricot.background.toStringAsFixed(2)} '),
      findsWidgets,
    );
    // The current orange fails in light mode; every candidate passes.
    expect(find.textContaining('fail'), findsOneWidget);
  });

  testWidgets('marks the chosen palette for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const ProviderScope(child: _Host(brightness: Brightness.light)),
    );

    void expectSelected(AccentPalette palette, {required bool selected}) =>
        expect(
          tester.getSemantics(find.byKey(PalettePicker.rowKey(palette))),
          isSemantics(
            isButton: true,
            hasSelectedState: true,
            isSelected: selected,
          ),
        );

    expectSelected(Palettes.current, selected: true);
    expectSelected(Palettes.coral, selected: false);
    final coral = find.byKey(PalettePicker.rowKey(Palettes.coral));
    await tester.ensureVisible(coral);
    await tester.tap(coral);
    await tester.pumpAndSettle();
    expectSelected(Palettes.coral, selected: true);
    expectSelected(Palettes.current, selected: false);
    semantics.dispose();
  });
}
