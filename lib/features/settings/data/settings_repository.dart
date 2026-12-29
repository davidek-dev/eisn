import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/design/palette.dart';
import '../../cues/domain/cue.dart';

part 'settings_repository.g.dart';

/// Reads and writes the user's settings on the device, in the
/// `app_settings` table of the app database (ADR 0001).
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// Key of the chosen colour theme. The value is an [AccentPalette.id].
  static const String paletteKey = 'theme.palette';

  /// Keys of the cue settings (EIS-86). The value is `true` or `false`.
  static const String cueSoundKey = 'cues.sound';
  static const String cueHapticsKey = 'cues.haptics';

  /// Whether map tiles may be loaded from the internet (ADR 0007). The
  /// value is `true` or `false`; nothing stored means not asked yet.
  static const String mapOnlineKey = 'map.online';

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

  Future<String?> _read(String key) async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Whether the user allowed to load map tiles. Off until allowed.
  Future<bool> loadMapOnline() async => await _read(mapOnlineKey) == 'true';

  Future<void> saveMapOnline({required bool on}) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: mapOnlineKey, value: '$on'),
      );

  /// The stored cue settings. Sound and haptics are on until switched off.
  Future<CueSettings> loadCueSettings() async => CueSettings(
    sound: await _read(cueSoundKey) != 'false',
    haptics: await _read(cueHapticsKey) != 'false',
  );

  /// Stores [settings] for the cues.
  Future<void> saveCueSettings(CueSettings settings) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.appSettings, [
        AppSettingsCompanion.insert(
          key: cueSoundKey,
          value: '${settings.sound}',
        ),
        AppSettingsCompanion.insert(
          key: cueHapticsKey,
          value: '${settings.haptics}',
        ),
      ]);
    });
  }
}

@riverpod
SettingsRepository settingsRepository(Ref ref) =>
    SettingsRepository(ref.watch(appDatabaseProvider));
