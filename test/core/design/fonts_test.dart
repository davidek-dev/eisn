import 'package:eisn/core/design/fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registers the Doto OFL license for the license page', () async {
    registerFontLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    final doto = entries.where((e) => e.packages.contains('Doto'));

    expect(doto, isNotEmpty);
    final text = doto.first.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('SIL Open Font License'));
    expect(text, contains('The Doto Project Authors'));
  });
}
