import 'package:eisn/core/design/nav_glass.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

/// The production palette: Sanzo Wada combination 332 (EIS-55). Values and
/// ratios are listed in docs/sources/colour-wada.md.
void main() {
  test('pins the coral colours', () {
    expect(EisnColors.darkAccent, const Color(0xFFF58E84));
    expect(EisnColors.lightAccent, const Color(0xFFCB2F43));
    expect(EisnColors.darkSecondary, const Color(0xFF48897E));
    expect(EisnColors.lightSecondary, const Color(0xFF307167));
    expect(EisnColors.darkTertiary, const Color(0xFF596756));
    expect(EisnColors.lightTertiary, const Color(0xFF253122));
  });

  // Acceptance criteria of EIS-37 and EIS-55, WCAG 2.x.
  for (final brightness in Brightness.values) {
    group('coral, ${brightness.name},', () {
      final theme = brightness == Brightness.dark
          ? EisnTheme.dark()
          : EisnTheme.light();
      final scheme = theme.colorScheme;
      final accent = scheme.primary;
      final background = theme.scaffoldBackgroundColor;
      final surface = scheme.surface;
      final colors = GlassColors.of(brightness);
      final glass = Color.alphaBlend(colors.fill, background);
      final lens = Color.alphaBlend(colors.lens, glass);

      test('accent reads as text on background and surface (4.5:1)', () {
        expect(contrast(accent, background), greaterThanOrEqualTo(4.5));
        expect(contrast(accent, surface), greaterThanOrEqualTo(4.5));
      });

      test('accent icon on the glass and on the lens (3:1)', () {
        expect(contrast(accent, glass), greaterThanOrEqualTo(3));
        expect(contrast(accent, lens), greaterThanOrEqualTo(3));
      });

      test('labels on the accent (4.5:1)', () {
        expect(contrast(scheme.onPrimary, accent), greaterThanOrEqualTo(4.5));
      });

      for (final (role, color) in [
        ('secondary', scheme.secondary),
        ('tertiary', scheme.tertiary),
      ]) {
        test('$role is a graphic colour on background and surface (3:1)', () {
          expect(contrast(color, background), greaterThanOrEqualTo(3));
          expect(contrast(color, surface), greaterThanOrEqualTo(3));
          expect(color, isNot(accent));
        });
      }
    });
  }

  test('role colours keep the hue of their Wada source', () {
    // (Wada source, drawn) for every role colour moved in lightness.
    const adjusted = [
      (Color(0xFF004F46), EisnColors.darkSecondary), // Dusky Green
      (Color(0xFF004F46), EisnColors.lightSecondary), // Dusky Green
      (Color(0xFF253122), EisnColors.darkTertiary), // Deep Slate Olive
    ];
    for (final (source, drawn) in adjusted) {
      final from = HSLColor.fromColor(source).hue;
      final to = HSLColor.fromColor(drawn).hue;
      final drift = (from - to).abs();
      // docs/sources/colour-wada.md: under 4 degrees, largest 3.3.
      expect(drift < 180 ? drift : 360 - drift, lessThan(4));
    }
  });
}
