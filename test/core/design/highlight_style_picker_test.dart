import 'package:eisn/core/design/highlight_style_picker.dart';
import 'package:eisn/core/design/navigation_bar.dart';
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
      harness(value: NavHighlightStyle.square, onChanged: (_) {}),
    );

    expect(find.text('highlight style'), findsOneWidget);
    for (final style in NavHighlightStyle.values) {
      expect(find.text(style.name), findsOneWidget);
    }
    final button = tester.widget<SegmentedButton<NavHighlightStyle>>(
      find.byType(SegmentedButton<NavHighlightStyle>),
    );
    expect(button.selected, {NavHighlightStyle.square});
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports the tapped style', (tester) async {
    final picked = <NavHighlightStyle>[];
    await tester.pumpWidget(
      harness(value: NavHighlightStyle.square, onChanged: picked.add),
    );

    await tester.tap(find.text('ring'));
    await tester.pump();

    expect(picked, [NavHighlightStyle.ring]);
  });
}
