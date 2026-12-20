import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:eisn/core/design/typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

void main() {
  final themes = {'dark': EisnTheme.dark(), 'light': EisnTheme.light()};

  group('DotMatrix', () {
    test('uses the bundled Doto family', () {
      expect(DotMatrix.fontFamily, 'Doto');
    });

    test('pins the weight and roundness axes of the variable font', () {
      for (final weight in [FontWeight.w400, FontWeight.w600]) {
        final style = DotMatrix.style(
          fontSize: TypeScale.step(3),
          weight: weight,
        );
        expect(
          style.fontVariations,
          containsAll([
            FontVariation('wght', weight.value.toDouble()),
            const FontVariation('ROND', DotMatrix.roundness),
          ]),
        );
        // Both set, so the weight holds whether or not the platform reads
        // the variation axis.
        expect(style.fontWeight, weight);
        expect(style.fontFamily, DotMatrix.fontFamily);
        // Doto has no GSUB table: OpenType features would do nothing.
        expect(style.fontFeatures, isNull);
      }
    });

    test('gives smaller numbers heavier dots, so they keep their ink', () {
      expect(
        DotMatrix.smallWeight.value,
        greaterThan(DotMatrix.largeWeight.value),
      );
      // Light dots read as grey at number sizes: at least regular weight.
      expect(DotMatrix.largeWeight.value, greaterThanOrEqualTo(400));
      expect(DotMatrix.smallWeight.value, lessThanOrEqualTo(700));
    });
  });

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    group('$name theme', () {
      test('uses the dot-matrix face for large and small numbers only', () {
        final numbers = theme.extension<NumberTheme>();
        expect(numbers, isNotNull);
        for (final style in [numbers!.large, numbers.small]) {
          expect(style.fontFamily, DotMatrix.fontFamily);
        }
        for (final style in [numbers.display, numbers.large, numbers.small]) {
          expect(style.color, theme.colorScheme.onSurface);
        }
        expect(numbers.display.fontSize, greaterThan(numbers.large.fontSize!));
        expect(numbers.large.fontSize, greaterThan(numbers.small.fontSize!));
      });

      test('draws dot-matrix numbers in the foreground colour, readable', () {
        final numbers = theme.extension<NumberTheme>()!;
        for (final (style, weight) in [
          (numbers.large, DotMatrix.largeWeight),
          (numbers.small, DotMatrix.smallWeight),
        ]) {
          expect(style.color, theme.colorScheme.onSurface);
          expect(style.color, isNot(theme.colorScheme.onSurfaceVariant));
          expect(style.fontWeight, weight);
          expect(
            contrast(style.color!, theme.scaffoldBackgroundColor),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            contrast(style.color!, theme.colorScheme.surface),
            greaterThanOrEqualTo(4.5),
          );
        }
      });

      test('sets small numbers half a step above body text', () {
        final small = theme.extension<NumberTheme>()!.small;
        expect(small.fontSize, TypeScale.smallNumber);
        expect(TypeScale.smallNumber, TypeScale.step(0.5));
        expect(
          small.fontSize,
          greaterThan(theme.textTheme.bodyLarge!.fontSize!),
        );
      });

      test(
        'sets display numbers three quarters of a step below displayLarge',
        () {
          final display = theme.extension<NumberTheme>()!.display;
          expect(display.fontSize, TypeScale.displayNumber);
          expect(TypeScale.displayNumber, TypeScale.step(3.25));
          // About 72 dp: big enough to lead, small enough not to shout.
          expect(TypeScale.displayNumber, closeTo(71.7, 0.1));
          expect(
            display.fontSize,
            lessThan(theme.textTheme.displayLarge!.fontSize!),
          );
          expect(display.letterSpacing, Tracking.display);
        },
      );

      test('sets display numbers in the thin text face for readability', () {
        final display = theme.extension<NumberTheme>()!.display;
        final text = theme.textTheme.displayLarge!;
        expect(display.fontFamily, isNot(DotMatrix.fontFamily));
        // No family of its own: it inherits the text face of the theme.
        expect(display.fontFamily, isNull);
        expect(display.fontVariations, isNull);
        expect(display.fontWeight, text.fontWeight);
        expect(display.height, Leading.display);
        expect(
          display.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      });

      test('never uses the dot-matrix face for text styles', () {
        final text = theme.textTheme;
        for (final style in [
          text.displayLarge,
          text.displayMedium,
          text.headlineMedium,
          text.titleLarge,
          text.bodyLarge,
          text.bodyMedium,
          text.labelSmall,
        ]) {
          expect(style?.fontFamily, isNot(DotMatrix.fontFamily));
        }
      });

      test('sets text on the golden-ratio type scale', () {
        final text = theme.textTheme;
        expect(text.bodyLarge!.fontSize, TypeScale.step(0));
        expect(text.titleLarge!.fontSize, TypeScale.step(1));
        expect(text.headlineMedium!.fontSize, TypeScale.step(2));
        expect(text.displayMedium!.fontSize, TypeScale.step(3));
        expect(text.labelSmall!.fontSize, TypeScale.caption);
      });

      test('uses thin weights and generous leading', () {
        final text = theme.textTheme;
        expect(text.displayLarge!.fontWeight, FontWeight.w200);
        expect(text.bodyLarge!.fontWeight, FontWeight.w300);
        expect(text.bodyLarge!.height, Leading.body);
        expect(text.displayLarge!.height, Leading.display);
      });

      test('uses the coral roles of the mode', () {
        final dark = theme.brightness == Brightness.dark;
        final scheme = theme.colorScheme;
        expect(
          scheme.primary,
          dark ? EisnColors.darkAccent : EisnColors.lightAccent,
        );
        expect(scheme.onPrimary, theme.scaffoldBackgroundColor);
        expect(
          scheme.secondary,
          dark ? EisnColors.darkSecondary : EisnColors.lightSecondary,
        );
        expect(
          scheme.tertiary,
          dark ? EisnColors.darkTertiary : EisnColors.lightTertiary,
        );
      });

      test('labels on the accent meet WCAG AA', () {
        final primary = theme.colorScheme.primary.computeLuminance();
        final onPrimary = theme.colorScheme.onPrimary.computeLuminance();
        final hi = primary > onPrimary ? primary : onPrimary;
        final lo = primary > onPrimary ? onPrimary : primary;
        expect((hi + 0.05) / (lo + 0.05), greaterThanOrEqualTo(4.5));
      });
    });
  }

  testWidgets('NumberTheme.of reads the styles from the ambient theme', (
    tester,
  ) async {
    late NumberTheme numbers;
    await tester.pumpWidget(
      MaterialApp(
        theme: EisnTheme.dark(),
        home: Builder(
          builder: (context) {
            numbers = NumberTheme.of(context);
            return Text('42', style: numbers.display);
          },
        ),
      ),
    );

    expect(find.text('42'), findsOneWidget);
    final text = tester.widget<Text>(find.text('42'));
    expect(text.style, EisnTheme.dark().extension<NumberTheme>()!.display);
  });

  test('themes built twice compare equal', () {
    expect(EisnTheme.dark(), EisnTheme.dark());
    expect(EisnTheme.light(), EisnTheme.light());
  });

  test('NumberTheme compares by value', () {
    final a = NumberTheme.withColor(EisnColors.darkForeground);
    final b = NumberTheme.withColor(EisnColors.darkForeground);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(NumberTheme.withColor(EisnColors.lightForeground)));
    expect(
      EisnTheme.dark().extension<NumberTheme>(),
      EisnTheme.dark().extension<NumberTheme>(),
    );
  });

  test('NumberTheme lerps between modes', () {
    final dark = themes['dark']!.extension<NumberTheme>()!;
    final light = themes['light']!.extension<NumberTheme>()!;
    expect(dark.lerp(light, 0).display.color, dark.display.color);
    expect(dark.lerp(light, 1).display.color, light.display.color);
  });
}
