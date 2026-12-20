import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host({double textScale = 1}) => MaterialApp(
  theme: EisnTheme.dark(),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const EisnGlassAppBar(title: 'a very long gallery title here'),
      body: ListView(children: [for (var i = 0; i < 30; i++) Text('row $i')]),
    ),
  ),
);

void main() {
  testWidgets('renders the title over a backdrop blur', (tester) async {
    await tester.pumpWidget(_host());
    expect(find.text('a very long gallery title here'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EisnGlassAppBar),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the title is a header for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host());
    expect(
      tester.getSemantics(find.text('a very long gallery title here')),
      matchesSemantics(label: 'a very long gallery title here', isHeader: true),
    );
    handle.dispose();
  });

  testWidgets('does not overflow at 200 % text', (tester) async {
    await tester.pumpWidget(_host(textScale: 2));
    expect(tester.takeException(), isNull);
    final scale = MediaQuery.textScalerOf(
      tester.element(find.text('a very long gallery title here')),
    ).scale(1);
    expect(scale, Sizes.toolbarTitleMaxScale);
    // A single line that fits inside the bar, ellipsised when too long.
    const bar = EisnGlassAppBar(title: '');
    final title = tester.getRect(find.text('a very long gallery title here'));
    final barRect = tester.getRect(find.byType(EisnGlassAppBar));
    expect(title.height, lessThanOrEqualTo(bar.preferredSize.height));
    expect(title.top, greaterThanOrEqualTo(barRect.top));
    expect(title.bottom, lessThanOrEqualTo(barRect.bottom));
    expect(title.right, lessThanOrEqualTo(barRect.right));
  });

  testWidgets('does not tint when content scrolls under it', (tester) async {
    await tester.pumpWidget(_host());
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(EisnGlassAppBar),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((box.decoration as BoxDecoration).color!.a, lessThan(1));
    expect(EisnTheme.dark().appBarTheme.scrolledUnderElevation, 0);
  });
}
