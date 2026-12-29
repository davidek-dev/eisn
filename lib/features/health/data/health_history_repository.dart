import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/time/clock.dart';
import '../domain/health_history.dart';
import 'health_data_source.dart';
import 'health_data_source_provider.dart';

part 'health_history_repository.g.dart';

/// Body and recovery values kept on the device. Health data: never log it.
///
/// Health Connect gives out 30 days only. Every value it returns is stored,
/// so the history grows beyond that.
class HealthHistoryRepository {
  HealthHistoryRepository(this._db);

  /// How far back Health Connect answers without an extra permission.
  static const windowDays = 30;

  final AppDatabase _db;

  Future<HealthHistory> load() async {
    final rows = await _db.select(_db.healthSamples).get();
    final kinds = HealthSampleKind.values.asNameMap();
    return HealthHistory([
      for (final row in rows)
        if (kinds[row.kind] case final kind?)
          HealthSample(kind, row.at.toLocal(), row.value),
    ]);
  }

  Future<void> saveAll(Iterable<HealthSample> samples) =>
      _db.batch((batch) {
        batch.insertAllOnConflictUpdate(_db.healthSamples, [
          for (final s in samples)
            HealthSamplesCompanion.insert(
              kind: s.kind.name,
              at: s.at,
              value: s.value,
            ),
        ]);
      });

  /// Reads the last [windowDays] days from [source] and keeps them. Returns
  /// false when Health Connect is missing or access was not given.
  Future<bool> sync(HealthDataSource source, DateTime now) async {
    if (await source.availability() != HealthAvailability.available) {
      return false;
    }
    if (!await source.hasWorkoutAccess()) return false;
    final to = nextMidnight(now);
    final from = DateTime(now.year, now.month, now.day - windowDays);
    final (weights, fat, sleep) = await (
      source.weights(from: from, to: to),
      source.bodyFat(from: from, to: to),
      source.sleep(from: from, to: to),
    ).wait;
    await saveAll([
      for (final w in weights)
        HealthSample(HealthSampleKind.weight, w.measuredAt, w.kilograms),
      for (final f in fat)
        HealthSample(HealthSampleKind.bodyFat, f.measuredAt, f.percent),
      for (final s in sleep)
        HealthSample(
          HealthSampleKind.sleep,
          s.end,
          s.duration.inMinutes / 60,
        ),
    ]);
    return true;
  }
}

@riverpod
HealthHistoryRepository healthHistoryRepository(Ref ref) =>
    HealthHistoryRepository(ref.watch(appDatabaseProvider));

/// The stored history. Loads what is on the device first and then adds what
/// Health Connect knows; a failed sync keeps the stored values.
@Riverpod(keepAlive: true)
class HealthHistoryStore extends _$HealthHistoryStore {
  @override
  Future<HealthHistory> build() =>
      ref.read(healthHistoryRepositoryProvider).load();

  /// Reads Health Connect and shows the new values.
  Future<void> sync() async {
    final repository = ref.read(healthHistoryRepositoryProvider);
    try {
      final read = await repository.sync(
        ref.read(healthDataSourceProvider),
        DateTime.now(),
      );
      if (!read) return;
      state = AsyncData(await repository.load());
    } on Object {
      // The stored values stay on screen.
    }
  }

  /// Keeps how rested the owner felt today, 1 to 5.
  Future<void> setRested(int value) async {
    final now = ref.read(nowProvider);
    final repository = ref.read(healthHistoryRepositoryProvider);
    await repository.saveAll([
      // One answer per day: always stored at the same minute.
      HealthSample(
        HealthSampleKind.rested,
        DateTime(now.year, now.month, now.day, 6),
        value.toDouble(),
      ),
    ]);
    state = AsyncData(await repository.load());
  }
}
