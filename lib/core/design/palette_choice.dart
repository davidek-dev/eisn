import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'palette.dart';

part 'palette_choice.g.dart';

/// The accent palette the app is drawn in.
///
/// Always [Palettes.current] unless the debug palette picker selects a
/// candidate, so release builds keep the current accent. Not persisted:
/// a restart goes back to [Palettes.current].
@Riverpod(keepAlive: true)
class PaletteChoice extends _$PaletteChoice {
  @override
  AccentPalette build() => Palettes.current;

  /// Draws the whole app in [palette].
  void select(AccentPalette palette) => state = palette;
}
