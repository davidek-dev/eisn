import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/plan_changes.dart';
import '../domain/plan_date.dart';

part 'plan_changes_store.g.dart';

/// Reads and writes [PlanChanges] as one setting, so it is part of the
/// backup like the plan itself.
class PlanChangesRepository {
  PlanChangesRepository(this._db);

  static const String key = 'plan.changes';

  final AppDatabase _db;

  Future<PlanChanges> load() async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return PlanChanges.decode(row?.value);
  }

  Future<void> save(PlanChanges changes) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: changes.encode()),
      );
}

@riverpod
PlanChangesRepository planChangesRepository(Ref ref) =>
    PlanChangesRepository(ref.watch(appDatabaseProvider));

/// The owner's changes to single days. The plan follows at once; a failed
/// write takes the change back and throws.
@Riverpod(keepAlive: true)
class PlanChangesStore extends _$PlanChangesStore {
  @override
  Future<PlanChanges> build() => ref.read(planChangesRepositoryProvider).load();

  Future<void> swap(PlanDate a, PlanDate b) =>
      _save((state.value ?? PlanChanges.none).swap(a, b));

  Future<void> setShorter(PlanDate day, {required bool shorter}) => _save(
    (state.value ?? PlanChanges.none).withShorter(day, shorter: shorter),
  );

  Future<void> clear() async {
    if (state.value?.isEmpty ?? true) return;
    await _save(PlanChanges.none);
  }

  Future<void> _save(PlanChanges changes) async {
    final previous = state;
    state = AsyncData(changes);
    try {
      await ref.read(planChangesRepositoryProvider).save(changes);
    } on Object {
      state = previous;
      rethrow;
    }
  }
}
