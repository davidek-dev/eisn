import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/design/fonts.dart';

void main() {
  registerFontLicenses();
  runApp(const ProviderScope(child: EisnApp()));
}
