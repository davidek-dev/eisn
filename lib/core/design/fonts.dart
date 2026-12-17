import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Path of the Doto license, shipped next to the font as the SIL Open Font
/// License 1.1 requires.
const String dotoLicenseAsset = 'assets/fonts/doto/OFL.txt';

/// Adds the licenses of bundled fonts to the app's license page.
///
/// Call once from `main` before `runApp`. The license text is loaded lazily
/// when the license page is opened.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(dotoLicenseAsset);
    yield LicenseEntryWithLineBreaks(const ['Doto'], text);
  });
}
