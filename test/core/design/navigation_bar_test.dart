import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/nav_glass.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _items = [
  EisnNavigationItem(icon: EisnIcons.plan, label: 'plan'),
  EisnNavigationItem(icon: EisnIcons.run, label: 'run'),
  EisnNavigationItem(icon: EisnIcons.strength, label: 'strength'),
  EisnNavigationItem(icon: EisnIcons.sleep, label: 'sleep'),
  EisnNavigationItem(icon: EisnIcons.body, label: 'body'),
];

Finder _icon(EisnIconData icon) =>
    find.byWidgetPredicate((w) => w is EisnIcon && w.icon == icon);

const _frame = Duration(milliseconds: 16);

class _Harness extends StatefulWidget {
  const _Harness({
    this.disableAnimations = false,
    this.textDirection = TextDirection.ltr,
  });

  final bool disableAnimations;
  final TextDirection textDirection;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: EisnTheme.dark(),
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

final _layer = find.byKey(EisnNavigationBar.highlightKey);

GlassLensPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_layer).painter! as GlassLensPainter;

/// The lens right now, in global coordinates.
Rect _pillRect(WidgetTester tester) => _painter(
  tester,
).indicatorRect(tester.getSize(_layer)).shift(tester.getTopLeft(_layer));

Size _restSize(WidgetTester tester) =>
    _painter(tester).restSize(tester.getSize(_layer));

/// [size], give or take rounding.
Matcher _about(Size size) => isA<Size>()
    .having((s) => s.width, 'width', moreOrLessEquals(size.width))
    .having((s) => s.height, 'height', moreOrLessEquals(size.height));

double _iconCenterX(WidgetTester tester, EisnIconData icon) =>
    tester.getCenter(_icon(icon)).dx;

double _iconScale(WidgetTester tester, EisnIconData icon) {
  final transform = find.ancestor(
    of: _icon(icon),
    matching: find.byType(Transform),
  );
  return tester
      .widget<Transform>(transform.first)
      .transform
      .getMaxScaleOnAxis();
}

Color? _iconColor(WidgetTester tester, EisnIconData icon) =>
    tester.widget<EisnIcon>(_icon(icon)).color;

void main() {
  final scheme = EisnTheme.dark().colorScheme;

  testWidgets('shows large icons only, no visible labels', (tester) async {
    await tester.pumpWidget(const _Harness());

    for (final item in _items) {
      expect(_icon(item.icon), findsOneWidget);
      expect(find.text(item.label), findsNothing);
      expect(
        tester.widget<EisnIcon>(_icon(item.icon)).size,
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

    await tester.tap(_icon(EisnIcons.sleep));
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
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.plan)),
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
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.run)),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.run)),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.strength)),
    );

    // D-pad: arrows move focus, the centre (Select) key activates.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(EisnNavigationBar.focusRingKey)).dx,
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.sleep)),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.sleep)),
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
              of: _icon(item.icon),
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

    await tester.press(_icon(EisnIcons.run));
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
    await tester.tap(_icon(EisnIcons.run));
    await tester.pumpAndSettle();

    expect(haptics, ['HapticFeedbackType.lightImpact']);
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.run)),
    );
  });

  testWidgets('draws the glass lens behind the active icon at rest', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    expect(_painter(tester).accent, scheme.primary);
    final rect = _pillRect(tester);
    expect(rect.size, _about(_restSize(tester)));
    expect(
      rect.center,
      offsetMoreOrLessEquals(tester.getCenter(_icon(EisnIcons.plan))),
    );
  });

  testWidgets('draws the active icon in the accent, others muted', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    expect(_iconColor(tester, EisnIcons.plan), scheme.primary);
    for (final item in _items.skip(1)) {
      expect(_iconColor(tester, item.icon), scheme.onSurfaceVariant);
    }

    await tester.tap(_icon(EisnIcons.sleep));
    await tester.pumpAndSettle();

    expect(_iconColor(tester, EisnIcons.sleep), scheme.primary);
    expect(_iconColor(tester, EisnIcons.plan), scheme.onSurfaceVariant);
  });

  testWidgets('slides the pill on a spring and stretches it while moving', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    final start = _pillRect(tester);
    final target = _iconCenterX(tester, EisnIcons.strength);

    await tester.tap(_icon(EisnIcons.strength));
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
    final target = _iconCenterX(tester, EisnIcons.run);

    await tester.tap(_icon(EisnIcons.run));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 380));

    // Visually settled: within a pixel of the target.
    expect(_pillRect(tester).center.dx, moreOrLessEquals(target, epsilon: 1));
  });

  testWidgets('pops the newly selected icon and returns it to rest', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    expect(_iconScale(tester, EisnIcons.plan), 1.0);

    await tester.tap(_icon(EisnIcons.run));
    await tester.pump();

    var peak = 1.0;
    for (var t = 0; t < 40; t++) {
      await tester.pump(_frame);
      final scale = _iconScale(tester, EisnIcons.run);
      if (scale > peak) peak = scale;
    }
    expect(peak, closeTo(Motion.iconPop, 0.015));

    await tester.pumpAndSettle();
    expect(_iconScale(tester, EisnIcons.run), 1.0);
  });

  testWidgets('does not pop icons the pill only passes over', (tester) async {
    await tester.pumpWidget(const _Harness());

    await tester.tap(_icon(EisnIcons.sleep));
    await tester.pump();

    var peak = 1.0;
    for (var t = 0; t < 40; t++) {
      await tester.pump(_frame);
      final scale = _iconScale(tester, EisnIcons.sleep);
      if (scale > peak) peak = scale;
      expect(_iconScale(tester, EisnIcons.run), 1.0);
      expect(_iconScale(tester, EisnIcons.strength), 1.0);
    }
    expect(peak, greaterThan(1.0));

    await tester.pumpAndSettle();
    expect(_iconScale(tester, EisnIcons.sleep), 1.0);
  });

  testWidgets('retargets mid-move without the pill jumping', (tester) async {
    await tester.pumpWidget(const _Harness());

    await tester.tap(_icon(EisnIcons.body));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 84));
    final earlier = _pillRect(tester);
    await tester.pump(_frame);
    final before = _pillRect(tester);
    expect(before.width, greaterThan(_restSize(tester).width));

    await tester.tap(_icon(EisnIcons.run));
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
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.run)),
    );
    expect(_pillRect(tester).size, _about(_restSize(tester)));
  });

  testWidgets('follows the selected item in right-to-left layouts', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness(textDirection: TextDirection.rtl));

    final plan = tester.getCenter(_icon(EisnIcons.plan));
    final body = tester.getCenter(_icon(EisnIcons.body));
    expect(plan.dx, greaterThan(body.dx));
    expect(_pillRect(tester).center.dx, moreOrLessEquals(plan.dx));

    await tester.tap(_icon(EisnIcons.sleep));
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
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.sleep)),
    );
    expect(_iconColor(tester, EisnIcons.sleep), scheme.primary);
  });

  testWidgets('changes instantly when animations are disabled', (tester) async {
    await tester.pumpWidget(const _Harness(disableAnimations: true));

    await tester.tap(_icon(EisnIcons.sleep));
    await tester.pump();

    final rect = _pillRect(tester);
    expect(
      rect.center.dx,
      moreOrLessEquals(_iconCenterX(tester, EisnIcons.sleep)),
    );
    expect(rect.size, _about(_restSize(tester)));
    expect(_iconScale(tester, EisnIcons.sleep), 1.0);
    expect(_iconColor(tester, EisnIcons.sleep), scheme.primary);
    expect(_iconColor(tester, EisnIcons.plan), scheme.onSurfaceVariant);

    await tester.pump(_frame);
    expect(_pillRect(tester), rect);
    expect(_iconScale(tester, EisnIcons.sleep), 1.0);
  });
}
