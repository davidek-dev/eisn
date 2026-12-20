import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme_view_model.dart';

/// The longest `main` waits for the stored theme before the first frame.
/// Past this the app starts in the default theme and the stored one
/// arrives when the read finishes.
const Duration themeLoadTimeout = Duration(seconds: 1);

/// Reads the colour theme before the first frame, so the startup animation
/// already draws in the chosen colours. Never throws and never waits longer
/// than [timeout]: a failed or stalled read leaves the default theme.
Future<void> loadThemeBeforeFirstFrame(
  ProviderContainer container, {
  Duration timeout = themeLoadTimeout,
}) async {
  try {
    await container.read(themeViewModelProvider.future).timeout(timeout);
  } on Object {
    // Timeout or error: the app starts with the default theme.
  }
}
