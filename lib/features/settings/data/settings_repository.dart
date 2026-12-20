import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/design/palette.dart';

part 'settings_repository.g.dart';

/// Reads and writes the user's settings on the device, in the
/// `app_settings` table of the app database (ADR 0001).
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// Key of the chosen colour theme. The value is an [AccentPalette.id].
  static const String paletteKey = 'theme.palette';

  /// The stored colour theme. [Palettes.defaultPalette] when nothing is
  /// stored, or when the stored id is not on offer any more.
  Future<AccentPalette> loadPalette() async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(paletteKey))).getSingleOrNull();
    return Palettes.byId(row?.value);
  }

  /// Stores [palette] as the colour theme.
  Future<void> savePalette(AccentPalette palette) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: paletteKey, value: palette.id),
      );
}

@riverpod
SettingsRepository settingsRepository(Ref ref) =>
    SettingsRepository(ref.watch(appDatabaseProvider));
