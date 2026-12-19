import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/design/fonts.dart';
import 'features/settings/presentation/theme_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final container = ProviderContainer();
  // Read the colour theme before the first frame, while the native splash
  // is still up, so the startup animation already draws in the chosen
  // colours. A failed read falls back to the default theme.
  try {
    await container.read(themeViewModelProvider.future);
  } on Object {
    // The app starts with the default theme.
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const EisnApp()),
  );
}
