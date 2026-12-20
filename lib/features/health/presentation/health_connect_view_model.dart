import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/training_session.dart';
import '../data/health_data_source.dart';
import '../data/health_data_source_provider.dart';
import '../domain/body_and_sleep.dart';
import '../domain/workout_matching.dart';

part 'health_connect_view_model.g.dart';

/// Days looked back for the recent runs.
const _runWindowDays = 7;

/// Days looked back for weight and body fat. Health Connect shares 30 days
/// of history by default.
const _bodyWindowDays = 30;

/// Days looked back for the last night's sleep.
const _sleepWindowDays = 2;

/// What the settings screen shows once Health Connect is connected.
/// Immutable.
final class HealthSummary {
  const HealthSummary({
    required this.plannedRuns,
    required this.foundRuns,
    required this.otherWorkouts,
    this.latestWeight,
    this.latestBodyFat,
    this.lastSleep,
  });

  /// Runs the plan prescribed in the last 7 days, today included.
  final int plannedRuns;

  /// Of those, the runs found in Health Connect.
  final int foundRuns;

  /// Recorded workouts that fit no planned session.
  final int otherWorkouts;

  final WeightSample? latestWeight;
  final BodyFatSample? latestBodyFat;
  final SleepSession? lastSleep;
}

/// What the Health Connect section shows. Immutable.
final class HealthConnectState {
  const HealthConnectState({
    required this.availability,
    this.hasAccess = false,
    this.accessDenied = false,
    this.summary,
  });

  final HealthAvailability availability;

  /// Whether the user allowed reading workouts.
  final bool hasAccess;

  /// True after a permission request that was not granted.
  final bool accessDenied;

  /// Recent data. Null until access is granted.
  final HealthSummary? summary;
}

/// ViewModel of the Health Connect section on the settings screen.
///
/// Reads only. Nothing it reads is stored: the numbers are recomputed on
/// every [refresh].
@riverpod
class HealthConnectViewModel extends _$HealthConnectViewModel {
  @override
  Future<HealthConnectState> build() => _load();

  /// Shows the system permission dialog, then loads the data.
  Future<void> connect() async {
    final source = ref.read(healthDataSourceProvider);
    final granted = await source.requestAccess();
    if (!ref.mounted) return;
    if (!granted) {
      state = const AsyncData(
        HealthConnectState(
          availability: HealthAvailability.available,
          accessDenied: true,
        ),
      );
      return;
    }
    await refresh();
  }

  /// Reads everything again.
  Future<void> refresh() async {
    // The clock is cached while someone listens. Read it again, so a
    // refresh after midnight looks at the new last 7 days.
    ref.invalidate(nowProvider);
    state = await AsyncValue.guard(_load);
  }

  /// Opens the store page of Health Connect.
  Future<void> install() => ref.read(healthDataSourceProvider).openInstall();

  Future<HealthConnectState> _load() async {
    final source = ref.read(healthDataSourceProvider);
    final availability = await source.availability();
    if (availability != HealthAvailability.available) {
      return HealthConnectState(availability: availability);
    }
    if (!await source.hasWorkoutAccess()) {
      return HealthConnectState(availability: availability);
    }
    return HealthConnectState(
      availability: availability,
      hasAccess: true,
      summary: await _summary(source),
    );
  }

  Future<HealthSummary> _summary(HealthDataSource source) async {
    final now = ref.read(nowProvider);
    final end = nextMidnight(now);
    final runsFrom = DateTime(
      now.year,
      now.month,
      now.day - _runWindowDays + 1,
    );
    final bodyFrom = DateTime(now.year, now.month, now.day - _bodyWindowDays);
    final sleepFrom = DateTime(now.year, now.month, now.day - _sleepWindowDays);

    final (workouts, weights, bodyFat, sleep) = await (
      source.workouts(from: runsFrom, to: end),
      source.weights(from: bodyFrom, to: end),
      source.bodyFat(from: bodyFrom, to: end),
      source.sleep(from: sleepFrom, to: end),
    ).wait;

    final settings = ref.read(planSettingsProvider);
    final today = PlanDate.fromLocal(now);
    final planned = <PlannedSession>[
      for (var i = _runWindowDays - 1; i >= 0; i--)
        if (dayPlanFor(today.addDays(-i), settings).runWalk != null)
          PlannedSession(date: today.addDays(-i), kind: SessionKind.run),
    ];
    final matching = matchWorkouts(planned, workouts);

    return HealthSummary(
      plannedRuns: planned.length,
      foundRuns: matching.matches.where((m) => m.isMatched).length,
      otherWorkouts: matching.unmatched.length,
      latestWeight: weights.lastOrNull,
      latestBodyFat: bodyFat.lastOrNull,
      lastSleep: sleep.lastOrNull,
    );
  }
}
