import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards EIS-111: the drift database (health data, GPS routes) must stay
/// out of Android Auto Backup and device transfer. drift_flutter stores it
/// as app_flutter/eisn.sqlite in the "root" domain.
void main() {
  const res = 'android/app/src/main/res/xml';
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  bool excludes(String xml, String domain, String path) => RegExp(
        '<exclude\\s+domain="$domain"\\s+path="$path"\\s*/>',
      ).hasMatch(xml);

  test('manifest references both rule files', () {
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(manifest, isNot(contains('allowBackup="true"')));
  });

  test('full backup rules exclude the database directory', () {
    final xml = File('$res/backup_rules.xml').readAsStringSync();
    expect(excludes(xml, 'root', 'app_flutter'), isTrue);
    expect(excludes(xml, 'database', '.'), isTrue);
  });

  test('data extraction rules exclude it from cloud and device transfer', () {
    final xml = File('$res/data_extraction_rules.xml').readAsStringSync();
    for (final section in ['cloud-backup', 'device-transfer']) {
      final m = RegExp('<$section>([\\s\\S]*?)</$section>').firstMatch(xml);
      expect(m, isNotNull, reason: section);
      expect(excludes(m!.group(1)!, 'root', 'app_flutter'), isTrue,
          reason: section);
      expect(excludes(m.group(1)!, 'database', '.'), isTrue, reason: section);
    }
  });
}
