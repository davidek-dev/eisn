import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/design/fonts.dart';
import 'features/settings/presentation/theme_startup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final container = ProviderContainer();
  await loadThemeBeforeFirstFrame(container);
  runApp(
    UncontrolledProviderScope(container: container, child: const EisnApp()),
  );
}
