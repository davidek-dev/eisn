import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/palette_picker.dart';
import 'package:eisn/core/design/palette_sample.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

void main() {
  for (final palette in [Palettes.coral, Palettes.sea, Palettes.amber]) {
    for (final brightness in Brightness.values) {
      testWidgets('draws the accent of ${palette.name}, ${brightness.name}', (
        tester,
      ) async {
        final theme = brightness == Brightness.dark
            ? EisnTheme.dark(palette: palette)
            : EisnTheme.light(palette: palette);
        await tester.pumpWidget(_host(theme, const PaletteSample()));
        final accent = palette.accent(brightness);
        final onAccent = palette.onPrimary(brightness);

        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.style!.backgroundColor!.resolve({}), accent);
        expect(button.style!.foregroundColor!.resolve({}), onAccent);

        final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bar.color, accent);

        expect(tester.widget<Text>(find.text('5:12')).style!.color, accent);
        expect(
          tester.widget<Text>(find.text('see the plan')).style!.color,
          accent,
        );
        expect(tester.widget<Text>(find.text('easy')).style!.color, onAccent);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the picker shows the sample in the chosen row only', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(child: _host(EisnTheme.dark(), const PalettePicker())),
    );

    Finder sampleIn(AccentPalette palette) => find.descendant(
      of: find.byKey(PalettePicker.rowKey(palette)),
      matching: find.byType(PaletteSample),
    );

    expect(find.byType(PaletteSample), findsOneWidget);
    expect(sampleIn(Palettes.current), findsOneWidget);

    final spinel = find.byKey(PalettePicker.rowKey(Palettes.spinel));
    await tester.ensureVisible(spinel);
    await tester.tapAt(tester.getTopLeft(spinel) + const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.byType(PaletteSample), findsOneWidget);
    expect(sampleIn(Palettes.spinel), findsOneWidget);
  });
}
