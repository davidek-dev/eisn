import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Run tracking starts a location service with a wake lock. geolocator does
/// not declare these permissions itself; without them the service fails on
/// the phone while every widget test still passes.
void main() {
  test('the manifest has every permission a run needs', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    for (final name in [
      'ACCESS_FINE_LOCATION',
      'ACCESS_COARSE_LOCATION',
      'FOREGROUND_SERVICE',
      'FOREGROUND_SERVICE_LOCATION',
      'WAKE_LOCK',
    ]) {
      expect(
        manifest,
        contains('android:name="android.permission.$name"'),
        reason: name,
      );
    }
  });
}
