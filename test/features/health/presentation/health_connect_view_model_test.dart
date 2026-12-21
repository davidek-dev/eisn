import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/health/data/health_data_source.dart';
import 'package:eisn/features/health/data/health_data_source_provider.dart';
import 'package:eisn/features/health/domain/body_and_sleep.dart';
import 'package:eisn/features/health/domain/health_workout.dart';
import 'package:eisn/features/health/presentation/health_connect_view_model.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../plan/test_plan_settings.dart';
import '../fake_health_data_source.dart';

void main() {
  // Thursday 17.12.2026. The plan runs from Tuesday 15.12., so the planned
  // runs of the last 7 days are Tuesday, Wednesday and Thursday.
  final thursday = DateTime(2026, 12, 17, 9);

  HealthWorkout workout(
    String uuid,
    DateTime start, {
    WorkoutKind kind = WorkoutKind.run,
  }) => HealthWorkout(
    uuid: uuid,
    start: start,
    end: start.add(const Duration(minutes: 30)),
    kind: kind,
    sourceName: 'test.source',
  );

  ProviderContainer containerWith(FakeHealthDataSource source) {
    final container = ProviderContainer.test(
      overrides: [
        healthDataSourceProvider.overrideWithValue(source),
        planSettingsProvider.overrideWithValue(testPlanSettings),
        nowProvider.overrideWithValue(thursday),
      ],
    );
    container.listen(healthConnectViewModelProvider, (_, _) {});
    return container;
  }

  Future<HealthConnectState> load(ProviderContainer container) =>
      container.read(healthConnectViewModelProvider.future);

  test('reports an unavailable Health Connect without reading', () async {
    final source = FakeHealthDataSource(
      availabilityValue: HealthAvailability.unavailable,
    );

    final state = await load(containerWith(source));

    expect(state.availability, HealthAvailability.unavailable);
    expect(state.hasAccess, isFalse);
    expect(state.summary, isNull);
  });

  test('waits for the user before reading anything', () async {
    final state = await load(containerWith(FakeHealthDataSource()));

    expect(state.availability, HealthAvailability.available);
    expect(state.hasAccess, isFalse);
    expect(state.summary, isNull);
  });

  test('summarises runs found against the plan, weight and sleep', () async {
    final source = FakeHealthDataSource(
      access: true,
      workoutList: [
        workout('tue', DateTime(2026, 12, 15, 7)),
        workout('wed', DateTime(2026, 12, 16, 7)),
        workout('bike', DateTime(2026, 12, 16, 18), kind: WorkoutKind.other),
        // Before the 7 day window: not counted.
        workout('old', DateTime(2026, 12, 10, 7)),
      ],
      weightList: [
        WeightSample(measuredAt: DateTime(2026, 12, 10), kilograms: 72),
        WeightSample(measuredAt: DateTime(2026, 12, 16), kilograms: 71.4),
      ],
      bodyFatList: [
        BodyFatSample(measuredAt: DateTime(2026, 12, 16), percent: 18.5),
      ],
      sleepList: [
        SleepSession(
          start: DateTime(2026, 12, 16, 23),
          end: DateTime(2026, 12, 17, 6, 30),
        ),
      ],
    );

    final summary = (await load(containerWith(source))).summary!;

    expect(summary.plannedRuns, 3);
    expect(summary.foundRuns, 2);
    expect(summary.otherWorkouts, 1);
    expect(summary.latestWeight!.kilograms, 71.4);
    expect(summary.latestBodyFat!.percent, 18.5);
    expect(summary.lastSleep!.duration, const Duration(hours: 7, minutes: 30));
  });

  test('connect asks for access and then loads the data', () async {
    final source = FakeHealthDataSource();
    final container = containerWith(source);
    await load(container);

    await container.read(healthConnectViewModelProvider.notifier).connect();

    final state = container.read(healthConnectViewModelProvider).requireValue;
    expect(source.requestCount, 1);
    expect(state.hasAccess, isTrue);
    expect(state.summary, isNotNull);
  });

  test('connect remembers a refusal', () async {
    final source = FakeHealthDataSource(grantOnRequest: false);
    final container = containerWith(source);
    await load(container);

    await container.read(healthConnectViewModelProvider.notifier).connect();

    final state = container.read(healthConnectViewModelProvider).requireValue;
    expect(state.hasAccess, isFalse);
    expect(state.accessDenied, isTrue);
    expect(state.summary, isNull);
  });

  test('refresh reads again', () async {
    final source = FakeHealthDataSource(access: true);
    final container = containerWith(source);
    expect((await load(container)).summary!.foundRuns, 0);

    source.workoutList = [workout('tue', DateTime(2026, 12, 15, 7))];
    await container.read(healthConnectViewModelProvider.notifier).refresh();

    final state = container.read(healthConnectViewModelProvider).requireValue;
    expect(state.summary!.foundRuns, 1);
  });

  test('refresh reads the clock again', () async {
    var clock = DateTime(2026, 12, 17, 23, 30);
    final source = FakeHealthDataSource(access: true);
    final container = ProviderContainer.test(
      overrides: [
        healthDataSourceProvider.overrideWithValue(source),
        planSettingsProvider.overrideWithValue(testPlanSettings),
        nowProvider.overrideWith((ref) => clock),
      ],
    );
    container.listen(healthConnectViewModelProvider, (_, _) {});
    // Thursday evening: runs on Tuesday, Wednesday and Thursday are planned.
    expect((await load(container)).summary!.plannedRuns, 3);

    // After midnight it is Friday, a rest day, and Tuesday 15.12. is still
    // inside the last 7 days: Tuesday, Wednesday, Thursday.
    clock = DateTime(2026, 12, 18, 0, 10);
    source.workoutList = [workout('fri', DateTime(2026, 12, 18, 0, 5))];
    await container.read(healthConnectViewModelProvider.notifier).refresh();

    final summary = container
        .read(healthConnectViewModelProvider)
        .requireValue
        .summary!;
    expect(summary.plannedRuns, 3);
    expect(summary.otherWorkouts, 1);
  });

  test('install opens the store page', () async {
    final source = FakeHealthDataSource(
      availabilityValue: HealthAvailability.updateRequired,
    );
    final container = containerWith(source);
    await load(container);

    await container.read(healthConnectViewModelProvider.notifier).install();

    expect(source.installCount, 1);
  });
}
