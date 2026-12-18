import 'package:eisn/core/design/highlight_style_picker.dart';
import 'package:eisn/core/design/nav_highlight_style.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget harness({
    required NavHighlightStyle value,
    required ValueChanged<NavHighlightStyle> onChanged,
  }) => MaterialApp(
    theme: EisnTheme.dark(),
    home: Scaffold(
      body: HighlightStylePicker(value: value, onChanged: onChanged),
    ),
  );

  testWidgets('offers every highlight style under a title', (tester) async {
    await tester.pumpWidget(
      harness(value: NavHighlightStyle.glass, onChanged: (_) {}),
    );

    expect(find.text('highlight style'), findsOneWidget);
    for (final style in NavHighlightStyle.values) {
      expect(find.text(style.label), findsOneWidget);
    }
    final button = tester.widget<SegmentedButton<NavHighlightStyle>>(
      find.byType(SegmentedButton<NavHighlightStyle>),
    );
    expect(button.selected, {NavHighlightStyle.glass});
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a 360 dp phone', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      harness(value: NavHighlightStyle.glass, onChanged: (_) {}),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports the tapped style', (tester) async {
    final picked = <NavHighlightStyle>[];
    await tester.pumpWidget(
      harness(value: NavHighlightStyle.glass, onChanged: picked.add),
    );

    await tester.tap(find.text(NavHighlightStyle.dot.label));
    await tester.pump();

    expect(picked, [NavHighlightStyle.dot]);
  });
}
