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
  for (final palette in [...Palettes.candidates, Palettes.current]) {
    for (final brightness in Brightness.values) {
      testWidgets('draws ${palette.name} by role, ${brightness.name}', (
        tester,
      ) async {
        final theme = brightness == Brightness.dark
            ? EisnTheme.dark(palette: palette)
            : EisnTheme.light(palette: palette);
        await tester.pumpWidget(_host(theme, PaletteSample(palette: palette)));
        final muted = theme.colorScheme.onSurfaceVariant;
        final primary = palette.accent(brightness);
        final tertiary = palette.tertiary?.of(brightness).color ?? muted;

        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.style!.backgroundColor!.resolve({}), primary);
        expect(
          button.style!.foregroundColor!.resolve({}),
          palette.onPrimary(brightness),
        );
        expect(tester.widget<Text>(find.text('4:55')).style!.color, primary);
        expect(
          tester.widget<Text>(find.text('swap session')).style!.color,
          primary,
        );
        // Sleep is the tertiary category.
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .color,
          tertiary,
        );
        // Every category also has a label (WCAG 1.4.1).
        for (final label in [
          'run · intervals',
          'strength · 25 min',
          'sleep · last night',
        ]) {
          expect(find.text(label), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the pills switch the palette and the sample follows', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(child: _host(EisnTheme.dark(), const PalettePicker())),
    );

    PaletteSample sample() =>
        tester.widget<PaletteSample>(find.byType(PaletteSample));
    expect(find.byType(PaletteSample), findsOneWidget);
    expect(sample().palette, Palettes.current);

    for (final palette in Palettes.candidates) {
      final pill = find.byKey(PalettePicker.pillKey(palette));
      await tester.ensureVisible(pill);
      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(sample().palette, palette);
      expect(
        tester.getSemantics(pill),
        isSemantics(isButton: true, hasSelectedState: true, isSelected: true),
      );
    }
    semantics.dispose();
  });
}
