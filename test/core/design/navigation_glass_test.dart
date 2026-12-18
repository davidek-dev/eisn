import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/nav_glass.dart';
import 'package:eisn/core/design/nav_highlight_style.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

const _items = [
  EisnNavigationItem(icon: EisnIcons.plan, label: 'plan'),
  EisnNavigationItem(icon: EisnIcons.run, label: 'run'),
  EisnNavigationItem(icon: EisnIcons.strength, label: 'strength'),
  EisnNavigationItem(icon: EisnIcons.sleep, label: 'sleep'),
  EisnNavigationItem(icon: EisnIcons.body, label: 'body'),
];

const _frame = Duration(milliseconds: 16);

/// Bottom system inset of a phone with gesture navigation.
const _gestureInset = 24.0;

const _glassStyles = [
  NavHighlightStyle.glass,
  NavHighlightStyle.backlit,
  NavHighlightStyle.dot,
];

class _Harness extends StatefulWidget {
  const _Harness({
    this.style,
    this.disableAnimations = false,
    this.textDirection = TextDirection.ltr,
    this.light = false,
  });

  /// Null uses the bar's default.
  final NavHighlightStyle? style;
  final bool disableAnimations;
  final TextDirection textDirection;
  final bool light;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    void select(int i) => setState(() => index = i);
    final style = widget.style;
    return MaterialApp(
      theme: widget.light ? EisnTheme.light() : EisnTheme.dark(),
      home: Directionality(
        textDirection: widget.textDirection,
        child: MediaQuery(
          data: MediaQueryData(
            size: MediaQuery.sizeOf(context),
            disableAnimations: widget.disableAnimations,
            padding: const EdgeInsets.only(bottom: _gestureInset),
            viewPadding: const EdgeInsets.only(bottom: _gestureInset),
          ),
          child: Scaffold(
            extendBody: true,
            body: ListView(
              children: [for (var i = 0; i < 40; i++) Text('row $i')],
            ),
            bottomNavigationBar: style == null
                ? EisnNavigationBar(
                    items: _items,
                    selectedIndex: index,
                    onSelected: select,
                  )
                : EisnNavigationBar(
                    items: _items,
                    selectedIndex: index,
                    style: style,
                    onSelected: select,
                  ),
          ),
        ),
      ),
    );
  }
}

Finder _icon(EisnIconData icon) =>
    find.byWidgetPredicate((w) => w is EisnIcon && w.icon == icon);

final _layer = find.byKey(EisnNavigationBar.highlightKey);

NavIndicatorPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_layer).painter! as NavIndicatorPainter;

/// The indicator's main shape, in global coordinates.
Rect _indicator(WidgetTester tester) => _painter(
  tester,
).indicatorRect(tester.getSize(_layer)).shift(tester.getTopLeft(_layer));

Rect _bar(WidgetTester tester) => tester.getRect(_layer);

double _iconX(WidgetTester tester, EisnIconData icon) =>
    tester.getCenter(_icon(icon)).dx;

Color _iconColor(WidgetTester tester, EisnIconData icon) =>
    tester.widget<EisnIcon>(_icon(icon)).color;

/// [size], give or take rounding.
Matcher _about(Size size) => isA<Size>()
    .having((s) => s.width, 'width', moreOrLessEquals(size.width))
    .having((s) => s.height, 'height', moreOrLessEquals(size.height));

void _narrow(WidgetTester tester, double width) {
  tester.view
    ..physicalSize = Size(width, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Width of the indicator at rest in the current bar.
double _restWidth(WidgetTester tester, NavHighlightStyle style) =>
    switch (style) {
      NavHighlightStyle.dot => Sizes.navigationDot,
      NavHighlightStyle.backlit =>
        _bar(tester).width / _items.length * BacklightPainter.stripWidth,
      _ => _painter(tester).restSize(_bar(tester).size).width,
    };

void main() {
  testWidgets('uses the glass lens by default', (tester) async {
    await tester.pumpWidget(const _Harness());
    expect(_painter(tester), isA<GlassLensPainter>());
  });

  for (final style in _glassStyles) {
    group('${style.label},', () {
      testWidgets('floats inset above the gesture area with one blur', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(style: style));

        final screen = tester.getRect(find.byType(Scaffold));
        final bar = _bar(tester);
        expect(bar.left, moreOrLessEquals(screen.left + Space.m));
        expect(bar.right, moreOrLessEquals(screen.right - Space.m));
        expect(bar.bottom, moreOrLessEquals(screen.bottom - _gestureInset));
        expect(bar.height, Sizes.navigationBar);
        expect(
          find.descendant(
            of: find.byType(EisnNavigationBar),
            matching: find.byType(BackdropFilter),
          ),
          findsOneWidget,
        );
      });

      testWidgets('lets the content scroll behind the bar', (tester) async {
        await tester.pumpWidget(_Harness(style: style));

        final list = tester.getRect(find.byType(ListView));
        expect(list.bottom, greaterThan(_bar(tester).bottom));
      });

      for (final light in [false, true]) {
        final mode = light ? 'light' : 'dark';
        final theme = light ? EisnTheme.light() : EisnTheme.dark();
        final scheme = theme.colorScheme;

        testWidgets('follows the selected icon and stays in the bar, $mode', (
          tester,
        ) async {
          await tester.pumpWidget(_Harness(style: style, light: light));

          final bar = _bar(tester);
          for (final item in _items) {
            await tester.tap(_icon(item.icon));
            await tester.pumpAndSettle();
            final rect = _indicator(tester);
            expect(rect.center.dx, moreOrLessEquals(_iconX(tester, item.icon)));
            expect(bar.inflate(0.01).contains(rect.topLeft), isTrue);
            expect(bar.inflate(0.01).contains(rect.bottomRight), isTrue);
          }
          expect(_painter(tester).accent, scheme.primary);
          expect(tester.takeException(), isNull);
        });

        testWidgets('marks the selected icon, others muted, $mode', (
          tester,
        ) async {
          await tester.pumpWidget(_Harness(style: style, light: light));
          final selected = style == NavHighlightStyle.dot
              ? scheme.onSurface
              : scheme.primary;

          expect(_iconColor(tester, EisnIcons.plan), selected);
          for (final item in _items.skip(1)) {
            expect(_iconColor(tester, item.icon), scheme.onSurfaceVariant);
          }

          await tester.tap(_icon(EisnIcons.sleep));
          await tester.pumpAndSettle();
          expect(_iconColor(tester, EisnIcons.sleep), selected);
          expect(_iconColor(tester, EisnIcons.plan), scheme.onSurfaceVariant);
        });
      }

      testWidgets('stretches toward where it goes, then settles back', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(style: style));
        final rest = _indicator(tester);
        final target = _iconX(tester, EisnIcons.strength);

        await tester.tap(_icon(EisnIcons.strength));
        await tester.pump();
        var maxWidth = 0.0;
        for (var t = 0; t < 40; t++) {
          await tester.pump(_frame);
          final rect = _indicator(tester);
          if (rect.width > maxWidth) maxWidth = rect.width;
        }
        expect(maxWidth, greaterThan(rest.width * 1.2));

        await tester.pumpAndSettle();
        final settled = _indicator(tester);
        expect(settled.center.dx, moreOrLessEquals(target));
        expect(settled.width, moreOrLessEquals(_restWidth(tester, style)));
        expect(settled.height, moreOrLessEquals(rest.height));
      });

      for (final direction in TextDirection.values) {
        testWidgets('stays inside a 360 dp bar, ${direction.name}', (
          tester,
        ) async {
          _narrow(tester, 360);
          await tester.pumpWidget(
            _Harness(style: style, textDirection: direction),
          );
          final bar = _bar(tester);

          Future<void> moveTo(EisnIconData icon) async {
            await tester.tap(_icon(icon));
            await tester.pump();
            for (var t = 0; t < 40; t++) {
              await tester.pump(_frame);
              final rect = _indicator(tester);
              expect(rect.left, greaterThanOrEqualTo(bar.left - 0.01));
              expect(rect.right, lessThanOrEqualTo(bar.right + 0.01));
            }
            await tester.pumpAndSettle();
            expect(
              _indicator(tester).center.dx,
              moreOrLessEquals(_iconX(tester, icon)),
            );
          }

          await moveTo(EisnIcons.body);
          await moveTo(EisnIcons.plan);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('follows the selected item right to left', (tester) async {
        await tester.pumpWidget(
          _Harness(style: style, textDirection: TextDirection.rtl),
        );
        final plan = _iconX(tester, EisnIcons.plan);
        expect(plan, greaterThan(_iconX(tester, EisnIcons.body)));
        final rest = _indicator(tester);
        expect(rest.center.dx, moreOrLessEquals(plan));

        await tester.tap(_icon(EisnIcons.sleep));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        // Moving left: the leading edge is left of the resting shape.
        expect(_indicator(tester).left, lessThan(rest.left - 1));

        await tester.pumpAndSettle();
        expect(
          _indicator(tester).center.dx,
          moreOrLessEquals(_iconX(tester, EisnIcons.sleep)),
        );
      });

      testWidgets('jumps and fades in quickly with reduced motion', (
        tester,
      ) async {
        await tester.pumpWidget(
          _Harness(style: style, disableAnimations: true),
        );
        final rest = _indicator(tester);

        await tester.tap(_icon(EisnIcons.sleep));
        await tester.pump();
        final rect = _indicator(tester);
        expect(
          rect.center.dx,
          moreOrLessEquals(_iconX(tester, EisnIcons.sleep)),
        );
        expect(rect.size, _about(rest.size));
        expect(_painter(tester).opacity, lessThan(0.2));

        await tester.pump(Motion.fast ~/ 2);
        expect(_indicator(tester).size, _about(rest.size));
        expect(_painter(tester).opacity, inExclusiveRange(0.2, 1));

        await tester.pump(Motion.fast);
        expect(_painter(tester).opacity, 1);
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets('shows a focus ring around the selected item', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(style: style));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        final ring = find.byKey(EisnNavigationBar.focusRingKey);
        expect(ring, findsOneWidget);
        expect(
          tester.getCenter(ring).dx,
          moreOrLessEquals(_iconX(tester, EisnIcons.plan)),
        );
        final rest = _painter(tester).restSize(_bar(tester).size);
        expect(tester.getSize(ring).width, rest.width + 2 * Space.xxs);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(
          _indicator(tester).center.dx,
          moreOrLessEquals(_iconX(tester, EisnIcons.run)),
        );
      });

      testWidgets('announces labels and the selected state', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(_Harness(style: style));

        for (final (i, item) in _items.indexed) {
          expect(
            tester.getSemantics(find.bySemanticsLabel(item.label)),
            isSemantics(
              label: item.label,
              hint: 'Tab ${i + 1} of 5',
              isButton: true,
              isSelected: i == 0,
              hasSelectedState: true,
              hasTapAction: true,
            ),
          );
        }
        semantics.dispose();
      });
    });
  }

  group('selected state contrast, at least 3:1 (WCAG 1.4.11)', () {
    for (final light in [false, true]) {
      final mode = light ? 'light' : 'dark';
      final theme = light ? EisnTheme.light() : EisnTheme.dark();
      final accent = theme.colorScheme.primary;
      final colors = GlassColors.of(theme.brightness);
      // The glass over the plain background. Busy content behind the blur
      // shifts this; the fill keeps it close.
      final glass = Color.alphaBlend(
        colors.fill,
        theme.scaffoldBackgroundColor,
      );

      test('A: accent icon on the lens and the lens on the glass, $mode', () {
        final lens = Color.alphaBlend(colors.lens, glass);
        expect(contrast(accent, lens), greaterThanOrEqualTo(3));
        expect(contrast(accent, glass), greaterThanOrEqualTo(3));
      });

      test('B: accent strip on the glass, accent icon in the glow, $mode', () {
        expect(contrast(accent, glass), greaterThanOrEqualTo(3));
        // The icon's centre is where the glow fades out.
        const iconCentre = 0.5 / BacklightPainter.glowReach;
        final glow = BacklightPainter.glowAlphaAt(iconCentre, colors.backlight);
        final behindIcon = Color.alphaBlend(
          accent.withValues(alpha: glow),
          glass,
        );
        expect(contrast(accent, behindIcon), greaterThanOrEqualTo(3));
      });

      test('C: accent dot and full-contrast icon on the glass, $mode', () {
        expect(contrast(accent, glass), greaterThanOrEqualTo(3));
        expect(
          contrast(theme.colorScheme.onSurface, glass),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });
}
