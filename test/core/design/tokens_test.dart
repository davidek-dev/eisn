import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contrast.dart';

void main() {
  group('TypeScale', () {
    test('step 0 is the base size', () {
      expect(TypeScale.step(0), TypeScale.base);
    });

    test('neighbouring steps keep the golden ratio', () {
      for (var n = -2; n < 5; n++) {
        expect(
          TypeScale.step(n + 1) / TypeScale.step(n),
          closeTo(TypeScale.ratio, 1e-9),
        );
      }
    });

    test('the ratio is the golden ratio', () {
      expect(TypeScale.ratio, closeTo(1.618, 1e-3));
    });

    test('half steps sit at the square root of the ratio', () {
      expect(TypeScale.step(0.5) / TypeScale.step(0), closeTo(1.2720, 1e-4));
    });

    test('the caption size stays readable', () {
      expect(TypeScale.caption, TypeScale.step(-0.5));
      expect(TypeScale.caption, greaterThanOrEqualTo(11));
    });
  });

  group('Leading', () {
    test('body text breathes on the golden ratio', () {
      expect(Leading.body, TypeScale.ratio);
    });

    test('display text is tighter than titles, titles tighter than body', () {
      expect(Leading.display, lessThan(Leading.title));
      expect(Leading.title, lessThan(Leading.body));
    });
  });

  group('Space', () {
    test('follows the Fibonacci sequence', () {
      const steps = [
        Space.xxs,
        Space.xs,
        Space.s,
        Space.m,
        Space.l,
        Space.xl,
        Space.xxl,
        Space.xxxl,
      ];
      for (var i = 2; i < steps.length; i++) {
        expect(steps[i], steps[i - 1] + steps[i - 2]);
      }
    });
  });

  group('Radii', () {
    test('follows the Fibonacci sequence', () {
      const steps = [Radii.xs, Radii.s, Radii.m, Radii.l, Radii.xl];
      for (var i = 2; i < steps.length; i++) {
        expect(steps[i], steps[i - 1] + steps[i - 2]);
      }
    });

    test('shares its steps with spacing', () {
      expect(Radii.xs, Space.xs);
      expect(Radii.s, Space.s);
      expect(Radii.m, Space.m);
      expect(Radii.l, Space.l);
      expect(Radii.xl, Space.xl);
    });
  });

  group('Sizes', () {
    test('tap targets meet the 48 dp minimum', () {
      expect(Sizes.tapTarget, greaterThanOrEqualTo(48));
    });

    test('icons sit on the Fibonacci scale', () {
      expect(Sizes.icon, Space.l);
    });

    test('navigation icons are larger than default icons', () {
      expect(Sizes.navigationIcon, greaterThan(Sizes.icon));
    });

    test('navigation highlights wrap the icon and fit a narrow phone', () {
      expect(Sizes.navigationHighlight, 44);
      expect(Sizes.navigationHighlightSlimWidth, closeTo(46, 1));
      expect(Sizes.navigationHighlightSlimHeight, closeTo(30, 1));
      expect(
        Sizes.navigationHighlightSlimWidth,
        greaterThan(Sizes.navigationHighlightSlimHeight),
      );
      for (final side in [
        Sizes.navigationHighlight,
        Sizes.navigationHighlightSlimWidth,
        Sizes.navigationHighlightSlimHeight,
      ]) {
        expect(side, greaterThan(Sizes.navigationIcon));
        // Five items on a 360 dp wide phone are 72 dp each.
        expect(side, lessThan(360 / 5));
        expect(side, lessThan(Sizes.navigationBar));
      }
    });
  });

  group('EisnColors contrast (WCAG AA)', () {
    const dark = (
      background: EisnColors.darkBackground,
      surface: EisnColors.darkSurface,
      foreground: EisnColors.darkForeground,
      muted: EisnColors.darkMuted,
    );
    const light = (
      background: EisnColors.lightBackground,
      surface: EisnColors.lightSurface,
      foreground: EisnColors.lightForeground,
      muted: EisnColors.lightMuted,
    );

    for (final (name, mode) in [('dark', dark), ('light', light)]) {
      test('$name foreground reads on background and surface', () {
        expect(
          contrast(mode.foreground, mode.background),
          greaterThanOrEqualTo(7),
        );
        expect(
          contrast(mode.foreground, mode.surface),
          greaterThanOrEqualTo(7),
        );
      });

      test('$name muted text reads on background and surface', () {
        expect(
          contrast(mode.muted, mode.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(contrast(mode.muted, mode.surface), greaterThanOrEqualTo(4.5));
      });
    }

    test('accent reads as text on the dark background', () {
      expect(
        contrast(EisnColors.accent, EisnColors.darkBackground),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}
