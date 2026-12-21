import '../../plan/domain/run_walk_plan.dart';
import 'run_interval_plan.dart';

/// Conversion of the plan's run/walk workouts to the run session's
/// [IntervalPlan]. Read-only use of the plan API; the plan engine is not
/// changed.
extension RunWalkIntervalPlanX on RunWalkInterval {
  /// The interval block alone: [repeats] times run, then walk. A walk of
  /// 0 s (continuous run) gives no walk segment.
  IntervalPlan toIntervalPlan({
    Duration warmUp = Duration.zero,
    Duration coolDown = Duration.zero,
  }) => IntervalPlan.repeated(
    run: Duration(seconds: runSeconds),
    walk: Duration(seconds: walkSeconds),
    repeats: repeats,
    warmUp: warmUp,
    coolDown: coolDown,
  );
}

extension RunWalkSessionIntervalPlanX on RunWalkSession {
  /// The whole outdoor part of the session: brisk warm-up walk, intervals,
  /// cool-down walk. The follow-up block (stretching or strength) is not
  /// part of the run and is left out.
  IntervalPlan toIntervalPlan() => interval.toIntervalPlan(
    warmUp: Duration(minutes: warmUpWalkMinutes),
    coolDown: Duration(minutes: coolDownWalkMinutes),
  );
}
