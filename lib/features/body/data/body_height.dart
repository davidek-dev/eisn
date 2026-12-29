import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

part 'body_height.g.dart';

/// The owner's height in centimetres as a setting, for the BMI.
class BodyHeightRepository {
  BodyHeightRepository(this._db);

  static const String key = 'body.heightCm';

  final AppDatabase _db;

  Future<int?> load() async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return int.tryParse(row?.value ?? '');
  }

  Future<void> save(int centimetres) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: '$centimetres'),
      );
}

@riverpod
BodyHeightRepository bodyHeightRepository(Ref ref) =>
    BodyHeightRepository(ref.watch(appDatabaseProvider));

/// The stored height, null until it is entered.
@riverpod
class BodyHeight extends _$BodyHeight {
  @override
  Future<int?> build() => ref.read(bodyHeightRepositoryProvider).load();

  Future<void> save(int centimetres) async {
    await ref.read(bodyHeightRepositoryProvider).save(centimetres);
    if (ref.mounted) state = AsyncData(centimetres);
  }
}
