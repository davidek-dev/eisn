import 'package:eisn/core/design/fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String> licenseOf(String package) async {
    final entries = await LicenseRegistry.licenses.toList();
    final matches = entries.where((e) => e.packages.contains(package));
    expect(matches, hasLength(1), reason: package);
    return matches.first.paragraphs.map((p) => p.text).join('\n');
  }

  setUpAll(registerFontLicenses);

  test('registers the Doto OFL license for the license page', () async {
    final text = await licenseOf('Doto');
    expect(text, contains('SIL Open Font License'));
    expect(text, contains('The Doto Project Authors'));
  });

  test('registers the MIT license of the Phosphor icons', () async {
    final text = await licenseOf('Phosphor Icons');
    expect(text, contains('MIT License'));
    expect(text, contains('Copyright (c) 2020-2021 Phosphor Icons'));
  });

  test('registers the MIT license of the Hugeicons icons', () async {
    final text = await licenseOf('Hugeicons');
    expect(text, contains('MIT License'));
    expect(text, contains('Copyright (c) 2024 Halal Labs'));
  });

  test(
    'registers the Apache-2.0 license of the Material Symbols icon',
    () async {
      final text = await licenseOf('Material Symbols');
      expect(text, contains('Apache License'));
      expect(text, contains('Version 2.0'));
    },
  );
}
