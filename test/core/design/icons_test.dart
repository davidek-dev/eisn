import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _all = [
  EisnIcons.plan,
  EisnIcons.run,
  EisnIcons.strength,
  EisnIcons.sleep,
  EisnIcons.body,
];

EisnIconPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(EisnIcon),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as EisnIconPainter;

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    Directionality(
      textDirection: direction,
      child: Center(child: child),
    );

void main() {
  group('path parser', () {
    test('reads absolute move, line, curves and close', () {
      final path = EisnIconPainter.parse('M1 2L3.5 2Q4 3 3.5 4C3 5 2 5 1 4Z');
      final bounds = path.getBounds();
      expect(bounds.left, moreOrLessEquals(1));
      expect(bounds.top, moreOrLessEquals(2));
      // Loose bounds: they include the control points.
      expect(bounds.right, moreOrLessEquals(4));
      expect(bounds.bottom, moreOrLessEquals(5));
    });

    test('reads negative and fractional numbers', () {
      final bounds = EisnIconPainter.parse('M-1.5 .5L2 -3Z').getBounds();
      expect(bounds, const Rect.fromLTRB(-1.5, -3, 2, 0.5));
    });

    test('rejects commands it does not know', () {
      expect(
        () => EisnIconPainter.parse('M0 0A1 1 0 0 1 2 2'),
        throwsFormatException,
      );
    });
  });

  group('icon set', () {
    for (final icon in _all) {
      test('${icon.name} fits the 24-unit box', () {
        for (final commands in icon.paths) {
          final bounds = EisnIconPainter.parse(commands).getBounds();
          expect(bounds.width + bounds.height, greaterThan(0));
          expect(bounds.left, greaterThanOrEqualTo(0));
          expect(bounds.top, greaterThanOrEqualTo(0));
          expect(bounds.right, lessThanOrEqualTo(24));
          expect(bounds.bottom, lessThanOrEqualTo(24));
        }
      });
    }

    test('draws Hugeicons as thin strokes of 1.0 and Phosphor filled', () {
      expect(EisnIcons.plan.style, EisnIconStyle.stroke);
      expect(EisnIcons.strength.style, EisnIconStyle.stroke);
      expect(EisnIcons.plan.strokeWidth, 1.0);
      expect(EisnIcons.strength.strokeWidth, 1.0);
      for (final icon in [EisnIcons.run, EisnIcons.sleep, EisnIcons.body]) {
        expect(icon.style, EisnIconStyle.fill);
      }
    });

    test('keeps optical corrections small', () {
      for (final icon in _all) {
        expect(icon.scale, inInclusiveRange(0.9, 1.1));
      }
    });
  });

  group('EisnIcon', () {
    testWidgets('takes its size and paints in the given colour', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const EisnIcon(
            EisnIcons.sleep,
            size: Sizes.navigationIcon,
            color: EisnColors.accent,
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(EisnIcon)),
        const Size.square(Sizes.navigationIcon),
      );
      final painter = _painter(tester);
      expect(painter.color, EisnColors.accent);
      expect(painter.halo, isNull);
      expect(find.byType(EisnIcon), paints..path(color: EisnColors.accent));
    });

    testWidgets('draws a halo under the icon when asked', (tester) async {
      await tester.pumpWidget(
        _host(
          const EisnIcon(
            EisnIcons.plan,
            color: EisnColors.darkBackground,
            halo: EisnColors.accent,
          ),
        ),
      );

      final paths = EisnIcons.plan.paths.length;
      expect(
        find.byType(EisnIcon),
        paintsExactlyCountTimes(
          #drawPath,
          paths * (Sizes.navigationIconHaloSteps + 1),
        ),
      );
    });

    testWidgets('mirrors only directional icons in right-to-left layouts', (
      tester,
    ) async {
      for (final (icon, mirrored) in [
        (EisnIcons.run, true),
        (EisnIcons.sleep, false),
      ]) {
        await tester.pumpWidget(
          _host(
            EisnIcon(icon, color: EisnColors.accent),
            direction: TextDirection.rtl,
          ),
        );
        expect(_painter(tester).mirror, mirrored, reason: icon.name);
      }

      await tester.pumpWidget(
        _host(const EisnIcon(EisnIcons.run, color: EisnColors.accent)),
      );
      expect(_painter(tester).mirror, isFalse);
    });

    testWidgets('adds nothing to the semantics tree', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(const EisnIcon(EisnIcons.body, color: EisnColors.accent)),
      );
      expect(
        tester.getSemantics(find.byType(EisnIcon)),
        isNot(isSemantics(label: 'body')),
      );
      semantics.dispose();
    });
  });
}
