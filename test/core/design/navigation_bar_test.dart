import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

final _pill = find.byKey(EisnNavigationBar.pillKey);

Rect _pillRect(WidgetTester tester) => tester.getRect(_pill);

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

void main() {
  final scheme = EisnTheme.dark().colorScheme;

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

  testWidgets('puts a rounded accent pill behind the active icon', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    final rect = _pillRect(tester);
    expect(rect.width, Sizes.navigationPillWidth);
    expect(rect.height, Sizes.navigationPillHeight);
    expect(
      rect.center,
      offsetMoreOrLessEquals(
        tester.getCenter(find.byIcon(Icons.calendar_today_outlined)),
      ),
    );
    expect(rect.width, greaterThan(Sizes.navigationIcon));
    expect(rect.height, greaterThan(Sizes.navigationIcon));

    final box = tester.widget<DecoratedBox>(_pill);
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, scheme.primary);
    expect(decoration.borderRadius, BorderRadius.circular(Radii.pill));
  });

  testWidgets('colors the active icon for the accent, others muted', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    expect(_iconColor(tester, Icons.calendar_today_outlined), scheme.onPrimary);
    for (final item in _items.skip(1)) {
      expect(_iconColor(tester, item.icon), scheme.onSurfaceVariant);
    }

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pumpAndSettle();

    expect(_iconColor(tester, Icons.bedtime_outlined), scheme.onPrimary);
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

    expect(maxWidth, greaterThan(Sizes.navigationPillWidth));
    expect(sawLeadingStretch, isTrue);
    // A slight overshoot past the target, then it settles back.
    expect(maxCenter, greaterThan(target));
    expect(maxCenter - target, lessThan((target - start.center.dx) * 0.05));

    await tester.pumpAndSettle();
    final rest = _pillRect(tester);
    expect(rest.center.dx, moreOrLessEquals(target));
    expect(rest.width, Sizes.navigationPillWidth);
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
    expect(before.width, greaterThan(Sizes.navigationPillWidth));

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
    expect(_pillRect(tester).width, Sizes.navigationPillWidth);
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
    expect(moving.width, greaterThan(Sizes.navigationPillWidth));
    expect(moving.right, lessThan(plan.dx + Sizes.navigationPillWidth / 2));

    await tester.pumpAndSettle();
    expect(
      _pillRect(tester).center.dx,
      moreOrLessEquals(_iconCenterX(tester, Icons.bedtime_outlined)),
    );
    expect(_iconColor(tester, Icons.bedtime_outlined), scheme.onPrimary);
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
    expect(rect.width, Sizes.navigationPillWidth);
    expect(_iconScale(tester, Icons.bedtime_outlined), 1.0);
    expect(_iconColor(tester, Icons.bedtime_outlined), scheme.onPrimary);
    expect(
      _iconColor(tester, Icons.calendar_today_outlined),
      scheme.onSurfaceVariant,
    );

    await tester.pump(_frame);
    expect(_pillRect(tester), rect);
    expect(_iconScale(tester, Icons.bedtime_outlined), 1.0);
  });
}
