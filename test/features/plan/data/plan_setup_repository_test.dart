import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/plan/data/plan_setup_repository.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late PlanSetupRepository repository;

  final setup = PlanSetup(
    runDays: {DateTime.tuesday, DateTime.thursday, DateTime.sunday},
    runWalkStart: PlanDate(2026, 12, 21),
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PlanSetupRepository(db);
  });

  tearDown(() => db.close());

  Future<void> put(String key, String value) => db
      .into(db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );

  test('there is no plan before one is stored', () async {
    expect(await repository.load(), isNull);
  });

  test('stores the plan and reads it back', () async {
    await repository.save(setup);

    expect(await repository.load(), setup);
  });

  test(
    'writes the days ascending, whatever the order they were picked in',
    () async {
      await repository.save(
        PlanSetup(runDays: {7, 2, 4}, runWalkStart: PlanDate(2026, 12, 21)),
      );

      final row =
          await (db.select(db.appSettings)
                ..where((s) => s.key.equals(PlanSetupRepository.runDaysKey)))
              .getSingle();
      expect(row.value, '2,4,7');
    },
  );

  test('a later plan replaces the earlier one in the same rows', () async {
    await repository.save(setup);
    final later = PlanSetup(
      runDays: {DateTime.monday},
      runWalkStart: PlanDate(2027, 1, 4),
    );
    await repository.save(later);

    expect(await repository.load(), later);
    expect(await db.select(db.appSettings).get(), hasLength(3));
  });

  test('survives opening the database again', () async {
    await repository.save(setup);

    expect(await PlanSetupRepository(db).load(), setup);
  });

  test('is no plan when only one of the two values is stored', () async {
    await put(PlanSetupRepository.runDaysKey, '2,3');
    expect(await repository.load(), isNull);

    await db.delete(db.appSettings).go();
    await put(PlanSetupRepository.runWalkStartKey, '2026-12-21');
    expect(await repository.load(), isNull);
  });

  for (final (name, days, start) in [
    ('days that are not numbers', 'tue,thu', '2026-12-21'),
    ('a weekday outside 1 to 7', '2,9', '2026-12-21'),
    ('an empty day list', '', '2026-12-21'),
    ('a date that does not exist', '2,3', '2026-02-30'),
    ('a date in another format', '2,3', '21.12.2026'),
  ]) {
    test('is no plan for $name', () async {
      await put(PlanSetupRepository.runDaysKey, days);
      await put(PlanSetupRepository.runWalkStartKey, start);

      expect(await repository.load(), isNull);
    });
  }

  test('a plan stored before the length was a choice still loads', () async {
    // Only the two keys of EIS-51: the owner's plan must not reset.
    await put(PlanSetupRepository.runDaysKey, '2,3,4,6,7');
    await put(PlanSetupRepository.runWalkStartKey, '2026-12-15');

    final loaded = await repository.load();

    expect(loaded, isNotNull);
    expect(loaded!.runDays, {2, 3, 4, 6, 7});
    expect(loaded.runWalkStart, PlanDate(2026, 12, 15));
    expect(loaded.distance, RaceDistance.fiveKm);
    expect(loaded.endDate, isNull);
  });

  test('stores the distance and the last day and reads them back', () async {
    final plan = PlanSetup(
      runDays: {2, 4, 7},
      runWalkStart: PlanDate(2026, 12, 21),
      distance: RaceDistance.halfMarathon,
      endDate: PlanDate(2027, 10, 3),
    );
    await repository.save(plan);

    expect(await repository.load(), plan);
  });

  test('a later plan without a last day removes the stored one', () async {
    await repository.save(
      PlanSetup(
        runDays: {2},
        runWalkStart: PlanDate(2026, 12, 21),
        endDate: PlanDate(2027, 4, 4),
      ),
    );
    await repository.save(setup);

    expect((await repository.load())!.endDate, isNull);
  });

  test('an unknown distance or unreadable last day is read safely', () async {
    await repository.save(setup);
    await put(PlanSetupRepository.distanceKey, 'ultra');
    expect((await repository.load())!.distance, RaceDistance.fiveKm);

    await put(PlanSetupRepository.endDateKey, 'soon');
    expect(await repository.load(), isNull);
  });
}
