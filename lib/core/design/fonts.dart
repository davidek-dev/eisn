import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Path of the Doto license, shipped next to the font as the SIL Open Font
/// License 1.1 requires.
const String dotoLicenseAsset = 'assets/fonts/doto/OFL.txt';

/// MIT license of the Phosphor icons in `EisnIcons`.
const String phosphorLicenseAsset = 'assets/icons/phosphor/LICENSE';

/// MIT license of the Hugeicons icons in `EisnIcons`.
const String hugeiconsLicenseAsset = 'assets/icons/hugeicons/LICENSE';

/// Apache-2.0 license of the Material Symbols icon in `EisnIcons`.
const String materialSymbolsLicenseAsset =
    'assets/icons/material_symbols/LICENSE';

/// Adds the licenses of bundled fonts and icons to the app's license page.
///
/// Call once from `main` before `runApp`. The license texts are loaded
/// lazily when the license page is opened.
void registerFontLicenses() {
  for (final (package, asset) in [
    ('Doto', dotoLicenseAsset),
    ('Phosphor Icons', phosphorLicenseAsset),
    ('Hugeicons', hugeiconsLicenseAsset),
    ('Material Symbols', materialSymbolsLicenseAsset),
  ]) {
    LicenseRegistry.addLicense(() async* {
      final text = await rootBundle.loadString(asset);
      yield LicenseEntryWithLineBreaks([package], text);
    });
  }
}
