import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/design/palette.dart';
import '../data/settings_repository.dart';

part 'theme_view_model.g.dart';

/// The colour theme chosen by the owner (EIS-50).
///
/// Kept alive: the app watches it for its whole life, and the startup
/// loads it before the first frame, so the app never shows another theme
/// first. The state is the chosen [AccentPalette].
@Riverpod(keepAlive: true)
class ThemeViewModel extends _$ThemeViewModel {
  @override
  Future<AccentPalette> build() =>
      ref.read(settingsRepositoryProvider).loadPalette();

  /// Shows [palette] at once and stores it. If storing fails the previous
  /// theme comes back, so the screen never shows a choice that is lost on
  /// the next start.
  Future<void> select(AccentPalette palette) async {
    final previous = state;
    state = AsyncData(palette);
    try {
      await ref.read(settingsRepositoryProvider).savePalette(palette);
    } on Object {
      state = previous;
    }
  }
}
