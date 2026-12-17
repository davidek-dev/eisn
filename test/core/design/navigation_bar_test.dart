import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/theme.dart';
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

class _Harness extends StatefulWidget {
  const _Harness({this.disableAnimations = false});

  final bool disableAnimations;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: EisnTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: widget.disableAnimations),
        child: Scaffold(
          bottomNavigationBar: EisnNavigationBar(
            items: _items,
            selectedIndex: index,
            onSelected: (i) => setState(() => index = i),
          ),
        ),
      ),
    );
  }
}

double _indicatorCenterX(WidgetTester tester) =>
    tester.getCenter(find.byKey(EisnNavigationBar.indicatorKey)).dx;

double _iconCenterX(WidgetTester tester, IconData icon) =>
    tester.getCenter(find.byIcon(icon)).dx;

double _iconScale(WidgetTester tester, IconData icon) {
  final scale = find.ancestor(
    of: find.byIcon(icon),
    matching: find.byType(ScaleTransition),
  );
  return tester.widget<ScaleTransition>(scale.first).scale.value;
}

void main() {
  testWidgets('shows icons only, no visible labels', (tester) async {
    await tester.pumpWidget(const _Harness());

    for (final item in _items) {
      expect(find.byIcon(item.icon), findsOneWidget);
      expect(find.text(item.label), findsNothing);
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

  testWidgets('selects the tapped item with a selection click', (tester) async {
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

    expect(haptics, ['HapticFeedbackType.selectionClick']);
    expect(
      _indicatorCenterX(tester),
      moreOrLessEquals(_iconCenterX(tester, Icons.directions_run_outlined)),
    );
  });

  testWidgets('animates the icon scale and the accent line', (tester) async {
    await tester.pumpWidget(const _Harness());
    final start = _indicatorCenterX(tester);
    final target = _iconCenterX(tester, Icons.fitness_center_outlined);

    expect(_iconScale(tester, Icons.calendar_today_outlined), 1.15);
    expect(_iconScale(tester, Icons.fitness_center_outlined), 1.0);

    await tester.tap(find.byIcon(Icons.fitness_center_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final midway = _indicatorCenterX(tester);
    expect(midway, greaterThan(start));
    expect(midway, lessThan(target));
    final scale = _iconScale(tester, Icons.fitness_center_outlined);
    expect(scale, greaterThan(1.0));
    expect(scale, lessThan(1.15));

    await tester.pumpAndSettle();
    expect(_indicatorCenterX(tester), moreOrLessEquals(target));
    expect(_iconScale(tester, Icons.fitness_center_outlined), 1.15);
    expect(_iconScale(tester, Icons.calendar_today_outlined), 1.0);
  });

  testWidgets('colors the selected icon with the accent', (tester) async {
    await tester.pumpWidget(const _Harness());
    final scheme = EisnTheme.dark().colorScheme;

    Color? colorOf(IconData icon) =>
        tester.widget<Icon>(find.byIcon(icon)).color;

    expect(colorOf(Icons.calendar_today_outlined), scheme.primary);
    expect(colorOf(Icons.directions_run_outlined), scheme.onSurfaceVariant);
  });

  testWidgets('changes instantly when animations are disabled', (tester) async {
    await tester.pumpWidget(const _Harness(disableAnimations: true));

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await tester.pump();

    final indicator = _indicatorCenterX(tester);
    expect(
      indicator,
      moreOrLessEquals(_iconCenterX(tester, Icons.bedtime_outlined)),
    );
    expect(_iconScale(tester, Icons.bedtime_outlined), 1.15);
    expect(_iconScale(tester, Icons.calendar_today_outlined), 1.0);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.bedtime_outlined)).color,
      EisnTheme.dark().colorScheme.primary,
    );

    await tester.pumpAndSettle();
    expect(_indicatorCenterX(tester), indicator);
  });
}
