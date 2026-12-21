import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/features/cues/domain/cue.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = SettingsRepository(db);
  });

  tearDown(() => db.close());

  test('coral is the theme before anything is stored', () async {
    expect(await repository.loadPalette(), Palettes.coral);
  });

  test('stores the chosen theme and reads it back', () async {
    await repository.savePalette(Palettes.olympic);

    expect(await repository.loadPalette(), Palettes.olympic);
  });

  test('a later choice replaces the earlier one in the same row', () async {
    await repository.savePalette(Palettes.sea);
    await repository.savePalette(Palettes.apricot);

    expect(await repository.loadPalette(), Palettes.apricot);
    expect(await db.select(db.appSettings).get(), hasLength(1));
  });

  test(
    'a stored id that is not on offer any more falls back to coral',
    () async {
      await db
          .into(db.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              key: SettingsRepository.paletteKey,
              value: 'amber',
            ),
          );

      expect(await repository.loadPalette(), Palettes.coral);
    },
  );

  test('survives opening the database again', () async {
    // The same file would be reopened on the next start: here the same
    // executor stands in for it.
    await repository.savePalette(Palettes.laelia);

    expect(await SettingsRepository(db).loadPalette(), Palettes.laelia);
  });

  test('cues are on before anything is stored', () async {
    expect(await repository.loadCueSettings(), const CueSettings());
  });

  test('stores the cue settings and reads them back', () async {
    const off = CueSettings(sound: false);
    await repository.saveCueSettings(off);

    expect(await repository.loadCueSettings(), off);

    await repository.saveCueSettings(const CueSettings(haptics: false));

    expect(
      await repository.loadCueSettings(),
      const CueSettings(haptics: false),
    );
  });
}
