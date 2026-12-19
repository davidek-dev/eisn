import 'package:eisn/core/design/nav_glass.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

ThemeData _theme(AccentPalette palette, Brightness brightness) =>
    brightness == Brightness.dark
    ? EisnTheme.dark(palette: palette)
    : EisnTheme.light(palette: palette);

void main() {
  group('Wada colours match docs/sources/colour-wada.md', () {
    test('ember is combination 285', () {
      expect(Palettes.ember.combination, 285);
      expect(Palettes.ember.dark.name, 'Peach Red');
      expect(Palettes.ember.dark.color, const Color(0xFFF15A30));
      expect(Palettes.ember.light.name, 'Burnt Sienna');
      expect(Palettes.ember.light.color, const Color(0xFFAE5224));
    });

    test('lagoon is combination 208', () {
      expect(Palettes.lagoon.combination, 208);
      expect(Palettes.lagoon.dark.name, 'Green Blue');
      expect(Palettes.lagoon.dark.color, const Color(0xFF099197));
      expect(Palettes.lagoon.light.name, 'Antwarp Blue');
      expect(Palettes.lagoon.light.color, const Color(0xFF007190));
    });

    test('coral is combination 332', () {
      expect(Palettes.coral.combination, 332);
      expect(Palettes.coral.dark.name, 'Coral Red');
      expect(Palettes.coral.dark.color, const Color(0xFFF58E84));
      expect(Palettes.coral.light.name, 'Scarlet');
      expect(Palettes.coral.light.color, const Color(0xFFCB2F43));
    });

    test('every candidate names its combination and companions', () {
      expect(Palettes.candidates, hasLength(3));
      for (final palette in Palettes.candidates) {
        expect(palette.combination, inInclusiveRange(1, 348));
        expect(palette.companions, isNotEmpty);
      }
      expect(Palettes.all.first, Palettes.current);
    });
  });

  group('the current palette is unchanged', () {
    for (final brightness in Brightness.values) {
      test(brightness.name, () {
        final theme = _theme(Palettes.current, brightness);
        expect(theme.colorScheme.primary, EisnColors.accent);
        expect(theme.colorScheme.onPrimary, EisnColors.darkBackground);
        final byDefault = brightness == Brightness.dark
            ? EisnTheme.dark()
            : EisnTheme.light();
        expect(byDefault, theme);
      });
    }
  });

  // Acceptance criteria of EIS-37, WCAG 2.x.
  group('candidate contrast', () {
    for (final palette in Palettes.candidates) {
      for (final brightness in Brightness.values) {
        group('${palette.name}, ${brightness.name},', () {
          final theme = _theme(palette, brightness);
          final scheme = theme.colorScheme;
          final accent = scheme.primary;
          final background = theme.scaffoldBackgroundColor;
          final colors = GlassColors.of(brightness);
          final glass = Color.alphaBlend(colors.fill, background);
          final lens = Color.alphaBlend(colors.lens, glass);

          test('uses its accent of the mode', () {
            expect(accent, palette.accent(brightness));
            expect(scheme.onPrimary, palette.onPrimary(brightness));
          });

          test('accent reads as text on background and surface (4.5:1)', () {
            expect(contrast(accent, background), greaterThanOrEqualTo(4.5));
            expect(contrast(accent, scheme.surface), greaterThanOrEqualTo(4.5));
          });

          test('accent icon on the glass and on the lens (3:1)', () {
            expect(contrast(accent, glass), greaterThanOrEqualTo(3));
            expect(contrast(accent, lens), greaterThanOrEqualTo(3));
          });

          test('labels on the accent (4.5:1)', () {
            expect(
              contrast(scheme.onPrimary, accent),
              greaterThanOrEqualTo(4.5),
            );
          });

          test('the picker shows the same ratios', () {
            final shown = PaletteContrast.of(palette, brightness);
            expect(
              shown.background,
              closeTo(contrast(accent, background), 1e-9),
            );
            expect(
              shown.surface,
              closeTo(contrast(accent, scheme.surface), 1e-9),
            );
            expect(shown.glass, closeTo(contrast(accent, glass), 1e-9));
            expect(shown.lens, closeTo(contrast(accent, lens), 1e-9));
            expect(
              shown.onPrimary,
              closeTo(contrast(scheme.onPrimary, accent), 1e-9),
            );
            expect(shown.passes, isTrue);
          });
        });
      }
    }

    test('the current orange fails on the light background', () {
      // Why the candidates exist: kept visible in the picker.
      expect(
        PaletteContrast.of(Palettes.current, Brightness.light).passes,
        isFalse,
      );
    });
  });
}
