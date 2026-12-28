import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late MorningRoutineRepository repository;
  final day = DateTime(2026, 12, 21);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = MorningRoutineRepository(db);
  });

  tearDown(() => db.close());

  test('nothing is ticked at first', () async {
    expect(await repository.checkedOn(day), isEmpty);
  });

  test('stores ticks per exercise and reads them back', () async {
    await repository.setChecked(day, Exercise.catCow, checked: true);
    await repository.setChecked(day, Exercise.plank, checked: true);

    expect(await repository.checkedOn(day), {Exercise.catCow, Exercise.plank});
  });

  test('ticking twice keeps one row', () async {
    await repository.setChecked(day, Exercise.catCow, checked: true);
    await repository.setChecked(day, Exercise.catCow, checked: true);

    expect(await repository.checkedOn(day), {Exercise.catCow});
  });

  test('reads the ticks of a range by day', () async {
    await repository.setChecked(day, Exercise.catCow, checked: true);
    await repository.setChecked(
      DateTime(2026, 12, 28),
      Exercise.plank,
      checked: true,
    );

    // The end is not part of the range.
    expect(
      await repository.checkedBetween(day, DateTime(2026, 12, 28)),
      {
        PlanDate(2026, 12, 21): {Exercise.catCow},
      },
    );
  });

  test('unticking removes the tick', () async {
    await repository.setChecked(day, Exercise.catCow, checked: true);
    await repository.setChecked(day, Exercise.catCow, checked: false);

    expect(await repository.checkedOn(day), isEmpty);
  });

  test('keeps days apart and ignores the time of day', () async {
    await repository.setChecked(
      DateTime(2026, 12, 21, 7, 30),
      Exercise.catCow,
      checked: true,
    );

    expect(await repository.checkedOn(DateTime(2026, 12, 21, 23)), {
      Exercise.catCow,
    });
    expect(await repository.checkedOn(DateTime(2026, 12, 22)), isEmpty);
  });
}
