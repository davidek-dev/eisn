import 'dart:async';

import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/plan_changes_store.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/plan_setup_repository.dart';
import 'package:eisn/features/plan/data/plan_setup_store.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_setup.dart';
import 'package:eisn/features/plan/domain/running_goal.dart';
import 'package:eisn/features/plan/presentation/plan_setup_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../home_fakes.dart';
import '../fake_plan_setup_repository.dart';

void main() {
  late FakePlanSetupRepository repository;

  /// A container with the stored plan loaded, as the startup leaves it.
  Future<ProviderContainer> container() async {
    final c = ProviderContainer.test(
      overrides: [
        planChangesRepositoryProvider.overrideWithValue(FakePlanChangesRepository()),
        planSetupRepositoryProvider.overrideWithValue(repository),
        // Monday evening: the start is the local day, not the time.
        nowProvider.overrideWithValue(DateTime(2026, 12, 21, 22, 30)),
      ],
    );
    await c.read(planSetupStoreProvider.future);
    // The screen keeps the view model alive while it is open.
    c.listen(planSetupViewModelProvider, (_, _) {});
    return c;
  }

  setUp(() => repository = FakePlanSetupRepository());

  test('starts from the run days of the interim plan', () async {
    final c = await container();

    expect(
      c.read(planSetupViewModelProvider).runDays,
      interimPlanSettings.runDays,
    );
  });

  test('starts from the run days of the stored plan', () async {
    repository.stored = PlanSetup(
      runDays: {DateTime.monday, DateTime.friday},
      runWalkStart: PlanDate(2026, 12, 1),
    );
    final c = await container();

    expect(c.read(planSetupViewModelProvider).runDays, {
      DateTime.monday,
      DateTime.friday,
    });
  });

  test('toggle picks and drops a weekday, and stores nothing', () async {
    final c = await container();
    final model = c.read(planSetupViewModelProvider.notifier);

    model.toggle(DateTime.monday);
    expect(c.read(planSetupViewModelProvider).runDays, contains(1));
    model.toggle(DateTime.monday);
    expect(c.read(planSetupViewModelProvider).runDays, isNot(contains(1)));
    expect(repository.stored, isNull);
  });

  test('cannot start without a run day', () async {
    final c = await container();
    final model = c.read(planSetupViewModelProvider.notifier);
    for (final day in interimPlanSettings.runDays) {
      model.toggle(day);
    }

    expect(c.read(planSetupViewModelProvider).canStart, isFalse);
    expect(await model.start(), isFalse);
    expect(repository.stored, isNull);
  });

  test('start stores the picked days beginning today', () async {
    final c = await container();
    final model = c.read(planSetupViewModelProvider.notifier);
    for (final day in interimPlanSettings.runDays) {
      model.toggle(day);
    }
    model.toggle(DateTime.monday);
    model.toggle(DateTime.thursday);

    expect(await model.start(), isTrue);

    expect(
      repository.stored,
      PlanSetup(
        runDays: {DateTime.monday, DateTime.thursday},
        runWalkStart: PlanDate(2026, 12, 21),
        endDate: c.read(planSetupViewModelProvider).endDate,
      ),
    );
    // The plan settings of the whole app follow.
    expect(c.read(planSettingsProvider).runDays, {
      DateTime.monday,
      DateTime.thursday,
    });
    expect(c.read(planSettingsProvider).runWalkStart, PlanDate(2026, 12, 21));
    expect(c.read(planSetupViewModelProvider).saving, isFalse);
  });

  test('a failed start reports it and keeps the picked days', () async {
    repository.failSaving = true;
    final c = await container();
    final model = c.read(planSetupViewModelProvider.notifier);

    expect(await model.start(), isFalse);

    final state = c.read(planSetupViewModelProvider);
    expect(state.saveFailed, isTrue);
    expect(state.saving, isFalse);
    expect(state.runDays, interimPlanSettings.runDays);
    // The plan of the app did not change.
    expect(c.read(planSettingsProvider), interimPlanSettings);

    // Picking another day clears the message, a retry can succeed.
    repository.failSaving = false;
    model.toggle(DateTime.monday);
    expect(c.read(planSetupViewModelProvider).saveFailed, isFalse);
    expect(await model.start(), isTrue);
  });

  test('ignores taps while the plan is being stored', () async {
    final gate = Completer<void>();
    final slow = _SlowRepository(gate.future);
    final c = ProviderContainer.test(
      overrides: [
        planChangesRepositoryProvider.overrideWithValue(FakePlanChangesRepository()),
        planSetupRepositoryProvider.overrideWithValue(slow),
        nowProvider.overrideWithValue(DateTime(2026, 12, 21, 9)),
      ],
    );
    await c.read(planSetupStoreProvider.future);
    c.listen(planSetupViewModelProvider, (_, _) {});
    final model = c.read(planSetupViewModelProvider.notifier);

    final started = model.start();
    expect(c.read(planSetupViewModelProvider).saving, isTrue);
    model.toggle(DateTime.monday);
    expect(
      c.read(planSetupViewModelProvider).runDays,
      interimPlanSettings.runDays,
    );
    expect(await _second(model), isFalse);

    gate.complete();
    expect(await started, isTrue);
    expect(slow.saves, 1);
  });

  group('length and distance', () {
    test('starts with 5 km and the shortest plan', () async {
      final state = (await container()).read(planSetupViewModelProvider);

      expect(state.distance, RaceDistance.fiveKm);
      expect(state.mode, PlanEndMode.weeks);
      expect(state.weeks, state.limits.minWeeks);
      expect(state.limits.minWeeks, 25);
      expect(state.endDate, state.limits.endOfWeeks(state.start, 25));
    });

    test('a longer distance raises the minimum and the weeks follow', () async {
      final c = await container();
      final model = c.read(planSetupViewModelProvider.notifier);
      model.setWeeks(20);
      model.selectDistance(RaceDistance.tenKm);

      final state = c.read(planSetupViewModelProvider);
      expect(state.limits.minWeeks, greaterThan(25));
      expect(state.weeks, greaterThanOrEqualTo(state.limits.minWeeks));
    });

    test('weeks stay within the suggested range', () async {
      final c = await container();
      final model = c.read(planSetupViewModelProvider.notifier);
      final limits = c.read(planSetupViewModelProvider).limits;

      model.setWeeks(1);
      expect(c.read(planSetupViewModelProvider).weeks, limits.minWeeks);
      model.setWeeks(500);
      expect(c.read(planSetupViewModelProvider).weeks, limits.maxWeeks);
    });

    test('a target date that is too close cannot be started', () async {
      final c = await container();
      final model = c.read(planSetupViewModelProvider.notifier);
      model.selectMode(PlanEndMode.date);
      expect(c.read(planSetupViewModelProvider).canStart, isFalse);

      model.setTargetDate(PlanDate(2027, 2, 1));
      final state = c.read(planSetupViewModelProvider);
      expect(state.dateTooEarly, isTrue);
      expect(state.canStart, isFalse);
      expect(state.earliestDate, state.limits.earliestEnd(state.start));
      expect(await model.start(), isFalse);
      expect(repository.stored, isNull);
    });

    test('a target date that is long enough starts the plan to it', () async {
      final c = await container();
      final model = c.read(planSetupViewModelProvider.notifier);
      model.selectDistance(RaceDistance.halfMarathon);
      model.selectMode(PlanEndMode.date);
      model.setTargetDate(PlanDate(2028, 1, 9));

      expect(await model.start(), isTrue);

      expect(
        repository.stored,
        PlanSetup(
          runDays: interimPlanSettings.runDays,
          runWalkStart: PlanDate(2026, 12, 21),
          distance: RaceDistance.halfMarathon,
          endDate: PlanDate(2028, 1, 9),
        ),
      );
      final settings = c.read(planSettingsProvider);
      expect(settings.goalDistance, RaceDistance.halfMarathon);
      expect(settings.endDate, PlanDate(2028, 1, 9));
    });

    test('the run days change the minimum', () async {
      final c = await container();
      final model = c.read(planSetupViewModelProvider.notifier);
      final before = c.read(planSetupViewModelProvider).limits.minWeeks;
      for (final day in interimPlanSettings.runDays.skip(1)) {
        model.toggle(day);
      }

      // One run day a week needs more weeks for the 12 reference runs.
      expect(
        c.read(planSetupViewModelProvider).limits.minWeeks,
        greaterThan(before),
      );
    });
  });
}

Future<bool> _second(PlanSetupViewModel model) => model.start();

class _SlowRepository extends FakePlanSetupRepository {
  _SlowRepository(this._gate);

  final Future<void> _gate;
  int saves = 0;

  @override
  Future<void> save(PlanSetup setup) async {
    saves++;
    await _gate;
    return super.save(setup);
  }
}
