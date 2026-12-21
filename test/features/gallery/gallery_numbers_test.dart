import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/typography.dart';
import 'package:eisn/features/gallery/presentation/gallery_numbers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows sample numbers in every number style', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: EisnTheme.dark(),
        home: const Scaffold(body: GalleryNumbers()),
      ),
    );

    final numbers = EisnTheme.dark().extension<NumberTheme>()!;
    TextStyle? styleOf(String text) =>
        tester.widget<Text>(find.text(text)).style;

    expect(styleOf('4:15'), numbers.display);
    expect(styleOf('8 x 90 s'), numbers.large);
    expect(styleOf('4:15 /km'), numbers.small);
    expect(styleOf('32 min'), numbers.small);
    expect(find.text('0123456789'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
