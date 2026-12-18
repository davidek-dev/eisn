import 'package:eisn/core/design/dot_block.dart';
import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

const _items = [
  EisnNavigationItem(icon: Icons.calendar_today_outlined, label: 'plan'),
  EisnNavigationItem(icon: Icons.directions_run_outlined, label: 'run'),
  EisnNavigationItem(icon: Icons.fitness_center_outlined, label: 'strength'),
  EisnNavigationItem(icon: Icons.bedtime_outlined, label: 'sleep'),
  EisnNavigationItem(icon: Icons.accessibility_new_outlined, label: 'body'),
];

const _frame = Duration(milliseconds: 16);

class _Harness extends StatefulWidget {
  const _Harness({
    this.disableAnimations = false,
    this.textDirection = TextDirection.ltr,
    this.light = false,
  });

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
    return MaterialApp(
      theme: widget.light ? EisnTheme.light() : EisnTheme.dark(),
      home: Directionality(
        textDirection: widget.textDirection,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: widget.disableAnimations),
          child: Scaffold(
            bottomNavigationBar: EisnNavigationBar(
              items: _items,
              selectedIndex: index,
              onSelected: (i) => setState(() => index = i),
            ),
          ),
        ),
      ),
    );
  }
}

final _block = find.byKey(EisnNavigationBar.highlightKey);

Rect _pillRect(WidgetTester tester) => tester.getRect(_block);

DotBlockPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_block).painter! as DotBlockPainter;

Size _restSize(WidgetTester tester) => _painter(tester).geometry.restSize;

/// [size], give or take rounding.
Matcher _about(Size size) => isA<Size>()
    .having((s) => s.width, 'width', moreOrLessEquals(size.width))
    .having((s) => s.height, 'height', moreOrLessEquals(size.height));

/// Shrinks the test window to a narrow phone, [width] dp wide.
void _narrow(WidgetTester tester, double width) {
  tester.view
    ..physicalSize = Size(width, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

double _iconCenterX(WidgetTester tester, IconData icon) =>
    tester.getCenter(find.byIcon(icon)).dx;

double _iconScale(WidgetTester tester, IconData icon) {
  final transform = find.ancestor(
    of: find.byIcon(icon),
    matching: find.byType(Transform),
  );
  return tester
      .widget<Transform>(transform.first)
      .transform
      .getMaxScaleOnAxis();
}

Color? _iconColor(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

List<Shadow> _iconHalo(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).shadows ?? const [];

void main() {
  final dark = EisnTheme.dark();
  final scheme = dark.colorScheme;

  testWidgets('shows large icons only, no visible labels', (tester) async {
    await tester.pumpWidget(const _Harness());

    for (final item in _items) {
      expect(find.byIcon(item.icon), findsOneWidget);
      expect(find.text(item.label), findsNothing);
      expect(
        tester.widget<Icon>(find.byIcon(item.icon)).size,
        Sizes.navigationIcon,
      );
    }
  });

  testWidgets('announces every label and the selected state', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const _Harness());

    for (final (i, item) in _items.indexed) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(item.label)),
        isSemantics(
          label: item.label,
          isButton: true,
          isSelected: i == 0,
          hasSelectedState: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
    }

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.bySemanticsLabel('sleep')),
      isSemantics(label: 'sleep', isSelected: true, hasSelectedState: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('plan')),
      isSemantics(label: 'plan', isSelected: false, hasSelectedState: true),
    );
    semantics.dispose();
  });

  testWidgets('announces the tab position as a hint', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const _Harness());

    for (final (i, item) in _items.indexed) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(item.label)),
        isSemantics(label: item.label, hint: 'Tab ${i + 1} of 5'),
      );
    }
    semantics.dispose();
  });

  testWidgets('works with the keyboard and shows a focus ring', (tester) async {
    await tester.pumpWidget(const _Harness());
    expect(find.byKey(EisnNavigationBar.focusRingKey), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final ring = find.byKey(EisnNavigationBar.focusRingKey);
    expect(ring, findsOneWidget);
    expect(
      tester.getCenter(ring).dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.calendar_today_outlined)),
    );
    final decoration =
        tester.widget<DecoratedBox>(ring).decoration as BoxDecoration;
    expect(decoration.color, isNull);
    expect(decoration.border, isNotNull);
    expect((decoration.border! as Border).top.color, scheme.onSurface);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(EisnNavigationBar.focusRingKey)).dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.directions_run_outlined)),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.directions_run_outlined)),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.fitness_center_outlined)),
    );

    // D-pad: arrows move focus, the centre (Select) key activates.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(EisnNavigationBar.focusRingKey)).dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.bedtime_outlined)),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.bedtime_outlined)),
    );
  });

  testWidgets('has a tooltip with the label on every item', (tester) async {
    await tester.pumpWidget(const _Harness());

    for (final item in _items) {
      expect(
        find.byWidgetPredicate((w) => w is Tooltip && w.message == item.label),
        findsOneWidget,
      );
    }
  });

  testWidgets('tap targets are at least 48 x 48', (tester) async {
    await tester.pumpWidget(const _Harness());

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    for (final item in _items) {
      final size = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(item.icon),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('uses no ink ripple or highlight', (tester) async {
    await tester.pumpWidget(const _Harness());

    final bar = find.byType(EisnNavigationBar);
    expect(
      find.descendant(of: bar, matching: find.byType(InkResponse)),
      findsNothing,
    );

    await tester.press(find.byIcon(Icons.directions_run_outlined));
    await tester.pump(const Duration(milliseconds: 50));

    final material = Material.of(tester.element(bar));
    expect(material, paintsExactlyCountTimes(#drawCircle, 0));
  });

  testWidgets('selects the tapped item with a light impact', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(const _Harness());
    await tester.tap(find.byIcon(Icons.directions_run_outlined));
    await tester.pumpAndSettle();

    expect(haptics, ['HapticFeedbackType.lightImpact']);
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.directions_run_outlined)),
    );
  });

  testWidgets('draws a dot-matrix block in the accent behind the icon', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    final painter = _painter(tester);
    expect(painter.color, scheme.primary);
    final rect = _pillRect(tester);
    expect(rect.size, _about(_restSize(tester)));
    expect(rect.height, Sizes.navigationHighlight);
    expect(rect.width, closeTo(Sizes.navigationHighlight, 2));
    expect(
      painter.geometry.columns(painter.block),
      hasLength(Sizes.navigationDots),
    );
  });

  testWidgets('draws the active icon in the background colour, others muted', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    expect(
      _iconColor(tester, Icons.calendar_today_outlined),
      dark.scaffoldBackgroundColor,
    );
    for (final item in _items.skip(1)) {
      expect(_iconColor(tester, item.icon), scheme.onSurfaceVariant);
    }

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pumpAndSettle();

    expect(
      _iconColor(tester, Icons.bedtime_outlined),
      dark.scaffoldBackgroundColor,
    );
    expect(
      _iconColor(tester, Icons.calendar_today_outlined),
      scheme.onSurfaceVariant,
    );
  });

  testWidgets('slides the pill on a spring and stretches it while moving', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    final start = _pillRect(tester);
    final target = _iconCenterX(tester, Icons.fitness_center_outlined);

    await tester.tap(find.byIcon(Icons.fitness_center_outlined));
    await tester.pump();

    var maxWidth = 0.0;
    var maxCenter = start.center.dx;
    var sawLeadingStretch = false;
    for (var t = 0; t < 40; t++) {
      await tester.pump(_frame);
      final rect = _pillRect(tester);
      if (rect.width > maxWidth) maxWidth = rect.width;
      if (rect.center.dx > maxCenter) maxCenter = rect.center.dx;
      // Stretching toward the travel direction: the leading (right) edge
      // has moved further than the trailing (left) edge.
      if (rect.right - start.right > rect.left - start.left + 1) {
        sawLeadingStretch = true;
      }
    }

    expect(maxWidth, greaterThan(_restSize(tester).width));
    expect(sawLeadingStretch, isTrue);
    // A slight overshoot past the target, then it settles back.
    expect(maxCenter, greaterThan(target));
    expect(maxCenter - target, lessThan((target - start.center.dx) * 0.05));

    await tester.pumpAndSettle();
    final rest = _pillRect(tester);
    expect(rest.center.dx, moreOrLessEquals(target));
    expect(rest.size, _about(_restSize(tester)));
  });

  testWidgets('settles within the spring duration budget', (tester) async {
    await tester.pumpWidget(const _Harness());
    final target = _iconCenterX(tester, Icons.directions_run_outlined);

    await tester.tap(find.byIcon(Icons.directions_run_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 380));

    // Visually settled: within a pixel of the target.
    expect(_pillRect(tester).center.dx, moreOrLessEquals(target, epsilon: 1));
  });

  testWidgets('pops the newly selected icon and returns it to rest', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    expect(_iconScale(tester, Icons.calendar_today_outlined), 1.0);

    await tester.tap(find.byIcon(Icons.directions_run_outlined));
    await tester.pump();

    var peak = 1.0;
    for (var t = 0; t < 40; t++) {
      await tester.pump(_frame);
      final scale = _iconScale(tester, Icons.directions_run_outlined);
      if (scale > peak) peak = scale;
    }
    expect(peak, closeTo(Motion.iconPop, 0.015));

    await tester.pumpAndSettle();
    expect(_iconScale(tester, Icons.directions_run_outlined), 1.0);
  });

  testWidgets('does not pop icons the pill only passes over', (tester) async {
    await tester.pumpWidget(const _Harness());

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pump();

    var peak = 1.0;
    for (var t = 0; t < 40; t++) {
      await tester.pump(_frame);
      final scale = _iconScale(tester, Icons.bedtime_outlined);
      if (scale > peak) peak = scale;
      expect(_iconScale(tester, Icons.directions_run_outlined), 1.0);
      expect(_iconScale(tester, Icons.fitness_center_outlined), 1.0);
    }
    expect(peak, greaterThan(1.0));

    await tester.pumpAndSettle();
    expect(_iconScale(tester, Icons.bedtime_outlined), 1.0);
  });

  testWidgets('retargets mid-move without the pill jumping', (tester) async {
    await tester.pumpWidget(const _Harness());

    await tester.tap(find.byIcon(Icons.accessibility_new_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 84));
    final earlier = _pillRect(tester);
    await tester.pump(_frame);
    final before = _pillRect(tester);
    expect(before.width, greaterThan(_restSize(tester).width));

    await tester.tap(find.byIcon(Icons.directions_run_outlined));
    await tester.pump(_frame);
    final after = _pillRect(tester);
    expect((after.width - before.width).abs(), lessThan(2));
    // The pill keeps its speed for a frame and then turns back: it never
    // moves further in one frame than it did just before the re-tap.
    final step = (before.center.dx - earlier.center.dx).abs();
    expect((after.center.dx - before.center.dx).abs(), lessThanOrEqualTo(step));

    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.directions_run_outlined)),
    );
    expect(_pillRect(tester).size, _about(_restSize(tester)));
  });

  testWidgets('follows the selected item in right-to-left layouts', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness(textDirection: TextDirection.rtl));

    final plan = tester.getCenter(find.byIcon(Icons.calendar_today_outlined));
    final body = tester.getCenter(
      find.byIcon(Icons.accessibility_new_outlined),
    );
    expect(plan.dx, greaterThan(body.dx));
    expect(_pillRect(tester).center.dx, moreOrLessEquals(plan.dx));

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    // Mid-move, the extra width reaches ahead, toward the left.
    final moving = _pillRect(tester);
    final rest = _restSize(tester);
    expect(moving.width, greaterThan(rest.width));
    expect(moving.right, lessThan(plan.dx + rest.width / 2));

    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.bedtime_outlined)),
    );
    expect(
      _iconColor(tester, Icons.bedtime_outlined),
      dark.scaffoldBackgroundColor,
    );
  });

  testWidgets('changes instantly when animations are disabled', (tester) async {
    await tester.pumpWidget(const _Harness(disableAnimations: true));

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pump();

    final rect = _pillRect(tester);
    expect(
      rect.center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.bedtime_outlined)),
    );
    expect(rect.size, _about(_restSize(tester)));
    expect(_iconScale(tester, Icons.bedtime_outlined), 1.0);
    expect(
      _iconColor(tester, Icons.bedtime_outlined),
      dark.scaffoldBackgroundColor,
    );
    expect(
      _iconColor(tester, Icons.calendar_today_outlined),
      scheme.onSurfaceVariant,
    );

    await tester.pump(_frame);
    expect(_pillRect(tester), rect);
    expect(_iconScale(tester, Icons.bedtime_outlined), 1.0);
  });

  for (final light in [false, true]) {
    final mode = light ? 'light' : 'dark';
    final theme = light ? EisnTheme.light() : EisnTheme.dark();

    group('dot block, $mode', () {
      testWidgets('is centred on the active icon and inside the bar', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(light: light));

        final bar = tester.getRect(find.byType(EisnNavigationBar));
        for (final item in _items) {
          await tester.tap(find.byIcon(item.icon));
          await tester.pumpAndSettle();
          final rect = _pillRect(tester);
          expect(
            rect.center,
            offsetMoreOrLessEquals(tester.getCenter(find.byIcon(item.icon))),
          );
          expect(bar.contains(rect.topLeft), isTrue);
          expect(bar.contains(rect.bottomRight), isTrue);
        }
        expect(_painter(tester).color, theme.colorScheme.primary);
        expect(tester.takeException(), isNull);
      });

      testWidgets('draws the icon inside in the background colour', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(light: light));

        expect(
          _iconColor(tester, Icons.calendar_today_outlined),
          theme.scaffoldBackgroundColor,
        );
        for (final item in _items.skip(1)) {
          expect(
            _iconColor(tester, item.icon),
            theme.colorScheme.onSurfaceVariant,
          );
          expect(_iconHalo(tester, item.icon), isEmpty);
        }

        await tester.tap(find.byIcon(Icons.bedtime_outlined));
        await tester.pumpAndSettle();
        expect(
          _iconColor(tester, Icons.bedtime_outlined),
          theme.scaffoldBackgroundColor,
        );
        expect(
          _iconColor(tester, Icons.calendar_today_outlined),
          theme.colorScheme.onSurfaceVariant,
        );
      });

      testWidgets('outlines the active icon in the accent to keep it legible', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(light: light));

        final halo = _iconHalo(tester, Icons.calendar_today_outlined);
        expect(halo, isNotEmpty);
        for (final shadow in halo) {
          expect(shadow.color, theme.colorScheme.primary);
          expect(
            shadow.offset.distance,
            moreOrLessEquals(Sizes.navigationIconHalo),
          );
        }
        // Spread all around the glyph.
        final sum = halo.fold(Offset.zero, (a, s) => a + s.offset);
        expect(sum.distance, moreOrLessEquals(0));
      });

      testWidgets('keeps icons muted until the dots reach them', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(light: light));
        await tester.tap(find.byIcon(Icons.accessibility_new_outlined));
        await tester.pump();

        var outlined = 0;
        for (var t = 0; t < 30; t++) {
          await tester.pump(_frame);
          final block = _pillRect(tester);
          for (final item in _items) {
            final icon = tester.getRect(find.byIcon(item.icon));
            if (_iconHalo(tester, item.icon).isNotEmpty) {
              outlined++;
              expect(block.inflate(0.5).overlaps(icon), isTrue);
            }
          }
        }
        expect(outlined, greaterThan(0));
      });

      testWidgets('keeps the small dots on the icons, not between them', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(light: light));
        final centres = [
          for (final item in _items) _iconCenterX(tester, item.icon),
        ];
        await tester.tap(find.byIcon(Icons.bedtime_outlined));
        await tester.pump();

        var sawGap = false;
        for (var t = 0; t < 30; t++) {
          await tester.pump(_frame);
          final painter = _painter(tester);
          // Small dots only ever sit on a real icon.
          for (final icon in painter.icons) {
            expect(centres.any((c) => (c - icon.x).abs() < 0.01), isTrue);
          }
          // When the block is between icons, its middle is full size.
          final middle = _pillRect(tester).center.dx;
          final clear = painter.icons.every(
            (icon) =>
                (icon.x - middle).abs() >
                Sizes.navigationIcon / 2 + painter.geometry.pitchX,
          );
          final between = centres.every(
            (c) => (c - middle).abs() > Sizes.navigationHighlight / 2,
          );
          if (between) {
            sawGap = true;
            expect(clear, isTrue);
          }
        }
        expect(sawGap, isTrue);
      });

      testWidgets('stretches while moving and settles back to 8 x 8 dots', (
        tester,
      ) async {
        await tester.pumpWidget(_Harness(light: light));
        final rest = _restSize(tester);
        await tester.tap(find.byIcon(Icons.fitness_center_outlined));
        await tester.pump();

        var maxWidth = 0.0;
        for (var t = 0; t < 40; t++) {
          await tester.pump(_frame);
          final rect = _pillRect(tester);
          if (rect.width > maxWidth) maxWidth = rect.width;
          expect(rect.height, moreOrLessEquals(rest.height));
        }
        expect(maxWidth, greaterThan(rest.width));
        expect(
          maxWidth,
          lessThanOrEqualTo(rest.width * (1 + Motion.pillStretch) + 0.01),
        );

        await tester.pumpAndSettle();
        expect(_pillRect(tester).size, _about(rest));
        final painter = _painter(tester);
        final columns = painter.geometry.columns(painter.block);
        expect(columns, hasLength(Sizes.navigationDots));
        expect(columns.every((c) => c.coverage == 1), isTrue);
        expect(tester.takeException(), isNull);
      });

      for (final direction in TextDirection.values) {
        testWidgets(
          'stays inside a 360 dp bar while moving, ${direction.name}',
          (tester) async {
            _narrow(tester, 360);
            await tester.pumpWidget(
              _Harness(light: light, textDirection: direction),
            );
            final bar = tester.getRect(find.byType(EisnNavigationBar));

            Future<void> moveTo(IconData icon) async {
              await tester.tap(find.byIcon(icon));
              await tester.pump();
              for (var t = 0; t < 40; t++) {
                await tester.pump(_frame);
                final rect = _pillRect(tester);
                expect(rect.left, greaterThanOrEqualTo(bar.left - 0.01));
                expect(rect.right, lessThanOrEqualTo(bar.right + 0.01));
              }
              await tester.pumpAndSettle();
              expect(
                _pillRect(tester).center.dx,
                moreOrLessEquals(_iconCenterX(tester, icon)),
              );
            }

            await moveTo(Icons.accessibility_new_outlined);
            await moveTo(Icons.calendar_today_outlined);
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets('fits the focus ring around the block', (tester) async {
        await tester.pumpWidget(_Harness(light: light));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        final ring = tester.getRect(find.byKey(EisnNavigationBar.focusRingKey));
        final block = _pillRect(tester);
        expect(ring.center, offsetMoreOrLessEquals(block.center));
        expect(ring.width, greaterThan(block.width));
        expect(ring.height, greaterThan(block.height));
        // One Space.xxs all around.
        expect(ring.left, moreOrLessEquals(block.left - Space.xxs));
        expect(ring.right, moreOrLessEquals(block.right + Space.xxs));
        expect(ring.top, moreOrLessEquals(block.top - Space.xxs));
        expect(ring.bottom, moreOrLessEquals(block.bottom + Space.xxs));
      });
    });
  }

  group('active icon contrast on the highlight', () {
    // The active icon is drawn in the background colour on the accent dots
    // and its accent outline. Between the dots the effective contrast is
    // lower, so legibility is also checked by eye on the phone.
    double ratio(ThemeData theme) =>
        contrast(theme.scaffoldBackgroundColor, theme.colorScheme.primary);

    test('dark mode meets 3:1 for icons with room to spare (about 6.0)', () {
      expect(ratio(EisnTheme.dark()), closeTo(6.02, 0.01));
      expect(ratio(EisnTheme.dark()), greaterThanOrEqualTo(3));
    });

    test('light mode is just under 3:1 (about 2.96) until EIS-37', () {
      // TODO(EIS-37): the new palette must lift this to 3.0 (WCAG 1.4.11
      // for UI icons). Raise the floor to 3 and drop the tolerance then.
      const eis37Floor = 2.9;
      expect(ratio(EisnTheme.light()), closeTo(2.96, 0.01));
      expect(ratio(EisnTheme.light()), greaterThanOrEqualTo(eis37Floor));
    });
  });
}
