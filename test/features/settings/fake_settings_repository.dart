import 'package:eisn/core/design/palette.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';

/// In-memory [SettingsRepository] for tests that must not open a database.
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([this.palette = Palettes.coral]);

  AccentPalette palette;

  /// Makes [savePalette] throw, to test the failure path.
  bool failSaving = false;

  @override
  Future<AccentPalette> loadPalette() async => palette;

  @override
  Future<void> savePalette(AccentPalette palette) async {
    if (failSaving) throw StateError('disk full');
    this.palette = palette;
  }
}
