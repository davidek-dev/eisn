import 'package:eisn/features/plan/data/plan_changes_store.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/plan_setup_repository.dart';
import 'package:eisn/features/plan/data/plan_setup_store.dart';
import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../home_fakes.dart';
import '../fake_plan_setup_repository.dart';

void main() {
  final created = PlanSetup(
    runDays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
    runWalkStart: PlanDate(2026, 12, 21),
  );

  ProviderContainer containerWith(FakePlanSetupRepository repository) =>
      ProviderContainer.test(
        overrides: [planChangesRepositoryProvider.overrideWithValue(FakePlanChangesRepository()),planSetupRepositoryProvider.overrideWithValue(repository)],
      );

  test('runs on the interim plan while no plan was created', () async {
    final c = containerWith(FakePlanSetupRepository());
    await c.read(planSetupStoreProvider.future);

    expect(c.read(planSettingsProvider), interimPlanSettings);
  });

  test('runs on the stored plan once it is loaded', () async {
    final c = containerWith(FakePlanSetupRepository(created));
    await c.read(planSetupStoreProvider.future);

    final settings = c.read(planSettingsProvider);
    expect(settings.runDays, created.runDays);
    expect(settings.runWalkStart, created.runWalkStart);
    expect(settings.week1Monday, interimPlanSettings.week1Monday);
    expect(settings.fiveKmTime, interimPlanSettings.fiveKmTime);
  });

  test('follows a plan that is created later', () async {
    final repository = FakePlanSetupRepository();
    final c = containerWith(repository);
    await c.read(planSetupStoreProvider.future);
    final seen = <Set<int>>[];
    c.listen(
      planSettingsProvider,
      (_, next) => seen.add(next.runDays),
      fireImmediately: true,
    );

    await c.read(planSetupStoreProvider.notifier).save(created);
    await c.pump();

    expect(seen.last, created.runDays);
    expect(repository.stored, created);
  });

  test('a failed save brings the previous plan back and throws', () async {
    final repository = FakePlanSetupRepository()..failSaving = true;
    final c = containerWith(repository);
    await c.read(planSetupStoreProvider.future);
    c.listen(planSettingsProvider, (_, _) {});

    await expectLater(
      c.read(planSetupStoreProvider.notifier).save(created),
      throwsStateError,
    );

    expect(c.read(planSetupStoreProvider).value, isNull);
    expect(c.read(planSettingsProvider), interimPlanSettings);
  });

  test('the interim plan trains for 5 km and goes on after 31.12.', () {
    expect(interimPlanSettings.extension, isNotNull);
    expect(
      dayPlanFor(PlanDate(2027, 1, 20), interimPlanSettings).phase,
      PlanPhase.active,
    );
    expect(
      dayPlanFor(
        interimPlanSettings.endDate!.addDays(1),
        interimPlanSettings,
      ).phase,
      PlanPhase.ended,
    );
  });

  test('a stored plan without a last day gets the shortest plan', () async {
    final c = containerWith(
      FakePlanSetupRepository(
        PlanSetup(runDays: {2, 4, 7}, runWalkStart: PlanDate(2026, 12, 15)),
      ),
    );
    await c.read(planSetupStoreProvider.future);

    final settings = c.read(planSettingsProvider);

    expect(settings.goalDistance, RaceDistance.fiveKm);
    expect(
      settings.endDate,
      settings
          .lengthLimits(RaceDistance.fiveKm)
          .shortestEnd(settings.runWalkStart),
    );
  });
}
