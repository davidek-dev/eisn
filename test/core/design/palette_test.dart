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

    // (name, combination, dark colour, dark hex, light colour, light hex)
    const sources = [
      ('cameo', 120, 'Cameo Pink', 0xFFE0B3B6, 'Pompeian Red', 0xFFAB2439),
      ('spinel', 277, 'Spinel Red', 0xFFF27291, 'Rosolanc Purple', 0xFFB73F74),
      ('laelia', 337, 'Laelia Pink', 0xFFCA92A8, 'Violet Carmine', 0xFF713B4C),
      ('sea', 284, 'Sea Green', 0xFF00B49B, 'Dusky Green', 0xFF004F46),
      ('benzol', 281, 'Benzol Green', 0xFF00978D, 'Antwarp Blue', 0xFF007190),
      ('frost', 49, "Pale King's Blue", 0xFFA7D4E4, 'Blue', 0xFF006EB8),
      (
        'olympic',
        67,
        'Olympic Blue',
        0xFF5A82B3,
        'Dark Tyrian Blue',
        0xFF12354E,
      ),
      ('amber', 288, 'Yellow Orange', 0xFFF99D1B, 'Sepia', 0xFF644B1E),
      ('apricot', 328, 'Apricot Orange', 0xFFF68C50, 'Brick Red', 0xFFA84222),
    ];
    for (final (name, combination, darkName, darkHex, lightName, lightHex)
        in sources) {
      test('$name is combination $combination', () {
        final palette = Palettes.candidates.singleWhere((p) => p.name == name);
        expect(palette.combination, combination);
        expect(palette.dark, NamedColor(darkName, Color(darkHex)));
        expect(palette.light, NamedColor(lightName, Color(lightHex)));
      });
    }

    test('every candidate is its own combination', () {
      expect(Palettes.candidates, hasLength(12));
      final names = {for (final p in Palettes.candidates) p.name};
      final combinations = {for (final p in Palettes.candidates) p.combination};
      expect(names, hasLength(Palettes.candidates.length));
      expect(combinations, hasLength(Palettes.candidates.length));
      for (final palette in Palettes.candidates) {
        expect(palette.combination, inInclusiveRange(1, 348));
        // The lighter colour of the combination goes to dark mode.
        expect(
          palette.dark.color.computeLuminance(),
          greaterThan(palette.light.color.computeLuminance()),
        );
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

  group('secondary and tertiary roles', () {
    // (palette, role, mode, Wada colour, source hex, drawn hex) as listed
    // in docs/sources/colour-wada.md.
    const table = [
      ('coral', 's', 'dark', 'Dusky Green', 0xFF004F46, 0xFF2C6E64),
      ('coral', 's', 'light', 'Dusky Green', 0xFF004F46, 0xFF004F46),
      ('coral', 't', 'dark', 'Deep Slate Olive', 0xFF253122, 0xFF596756),
      ('coral', 't', 'light', 'Deep Slate Olive', 0xFF253122, 0xFF253122),
      ('spinel', 's', 'dark', 'Olive', 0xFF837E31, 0xFF837E31),
      ('spinel', 's', 'light', 'Olive', 0xFF837E31, 0xFF837E31),
      ('spinel', 't', 'dark', 'Dull Violet Black', 0xFF1E0E3F, 0xFF675B93),
      ('spinel', 't', 'light', 'Dull Violet Black', 0xFF1E0E3F, 0xFF1E0E3F),
      ('laelia', 's', 'dark', 'Vistoris Lake', 0xFF6D4145, 0xFF85575B),
      ('laelia', 's', 'light', 'Vistoris Lake', 0xFF6D4145, 0xFF6D4145),
      ('benzol', 's', 'dark', 'Cobalt Green', 0xFF96D1AA, 0xFF96D1AA),
      ('benzol', 's', 'light', 'Cobalt Green', 0xFF96D1AA, 0xFF5D9672),
      ('benzol', 't', 'dark', 'Pale Lemon Yellow', 0xFFFFEFAE, 0xFFFFEFAE),
      ('benzol', 't', 'light', 'Pale Lemon Yellow', 0xFFFFEFAE, 0xFF9A8B4D),
      ('sea', 's', 'dark', 'Eugenia Red | A', 0xFFE2625E, 0xFFE2625E),
      ('sea', 's', 'light', 'Eugenia Red | A', 0xFFE2625E, 0xFFE2625E),
      ('sea', 't', 'dark', 'Apricot Yellow', 0xFFFFDD00, 0xFFFFDD00),
      ('sea', 't', 'light', 'Apricot Yellow', 0xFFFFDD00, 0xFF9F8A08),
      ('olympic', 's', 'dark', 'Dark Tyrian Blue', 0xFF12354E, 0xFF456884),
      ('olympic', 's', 'light', 'Olympic Blue', 0xFF5A82B3, 0xFF5A82B3),
      ('apricot', 's', 'dark', 'Light Porcelain Green', 0xFF00908A, 0xFF00908A),
      (
        'apricot',
        's',
        'light',
        'Light Porcelain Green',
        0xFF00908A,
        0xFF00908A,
      ),
      ('apricot', 't', 'dark', 'Vandyke Brown', 0xFF4B3317, 0xFF795E42),
      ('apricot', 't', 'light', 'Vandyke Brown', 0xFF4B3317, 0xFF4B3317),
      ('amber', 's', 'dark', 'Taupe Brown', 0xFF7A4456, 0xFF8B5365),
      ('amber', 's', 'light', 'Taupe Brown', 0xFF7A4456, 0xFF7A4456),
    ];

    for (final (name, role, mode, colour, source, drawn) in table) {
      test('$name ${role == 's' ? 'secondary' : 'tertiary'} $mode', () {
        final palette = Palettes.all.singleWhere((p) => p.name == name);
        final brightness = Brightness.values.byName(mode);
        final tone = (role == 's' ? palette.secondary : palette.tertiary)!.of(
          brightness,
        );
        expect(tone, ToneColor(colour, Color(source), Color(drawn)));
      });
    }

    test('the table covers every role', () {
      var roles = 0;
      for (final palette in Palettes.all) {
        if (palette.secondary != null) roles += 2;
        if (palette.tertiary != null) roles += 2;
      }
      expect(roles, table.length);
    });

    test('every palette of the shortlist has a secondary colour', () {
      for (final palette in Palettes.shortlist) {
        expect(palette.secondary, isNotNull, reason: palette.name);
      }
      expect(Palettes.current.secondary, isNull);
      expect(Palettes.current.tertiary, isNull);
    });

    for (final palette in Palettes.all) {
      for (final brightness in Brightness.values) {
        final roles = [
          ('secondary', palette.secondary),
          ('tertiary', palette.tertiary),
        ];
        for (final (role, colors) in roles) {
          if (colors == null) continue;
          final tone = colors.of(brightness);
          test('${palette.name} $role ${brightness.name}: graphics, '
              'at least 3:1', () {
            final theme = _theme(palette, brightness);
            expect(
              contrast(tone.color, theme.scaffoldBackgroundColor),
              greaterThanOrEqualTo(3),
            );
            expect(
              contrast(tone.color, theme.colorScheme.surface),
              greaterThanOrEqualTo(3),
            );
            expect(
              RoleContrast.of(tone.color, brightness),
              closeTo(
                [
                  contrast(tone.color, theme.scaffoldBackgroundColor),
                  contrast(tone.color, theme.colorScheme.surface),
                ].reduce((a, b) => a < b ? a : b),
                1e-9,
              ),
            );
            expect(tone.color, isNot(palette.accent(brightness)));
          });

          test('${palette.name} $role ${brightness.name}: '
              'adjusted in lightness only', () {
            if (!tone.adjusted) {
              // Unchanged colours pass as they are.
              expect(tone.color, tone.source);
              return;
            }
            // The source misses 3:1 in this mode, which is why it moved.
            expect(RoleContrast.of(tone.source, brightness), lessThan(3));
            final from = HSLColor.fromColor(tone.source).hue;
            final to = HSLColor.fromColor(tone.color).hue;
            final drift = (from - to).abs();
            expect(drift < 180 ? drift : 360 - drift, lessThan(8));
          });
        }
      }
    }

    for (final brightness in Brightness.values) {
      test('the theme carries the roles, ${brightness.name}', () {
        final scheme = _theme(Palettes.sea, brightness).colorScheme;
        expect(scheme.secondary, Palettes.sea.secondary!.of(brightness).color);
        expect(scheme.tertiary, Palettes.sea.tertiary!.of(brightness).color);
      });
    }
  });
}
