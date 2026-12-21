/// Pairs workouts recorded by other apps with the sessions the plan
/// prescribes.
///
/// Pure Dart. A workout belongs to a planned session when it falls on the
/// same local calendar day and has the same kind. The plan prescribes no
/// time of day, so the day is the only time criterion.
library;

import '../../plan/domain/plan_date.dart';
import '../../plan/domain/training_session.dart';
import 'health_workout.dart';

/// A session the plan prescribes for one calendar day.
final class PlannedSession {
  const PlannedSession({required this.date, required this.kind});

  final PlanDate date;
  final SessionKind kind;
}

/// A planned session and the workout that fulfils it, if any.
final class WorkoutMatch {
  const WorkoutMatch({required this.planned, this.workout});

  final PlannedSession planned;

  /// The recorded workout, or null when nothing was recorded for the day.
  final HealthWorkout? workout;

  bool get isMatched => workout != null;
}

/// The result of [matchWorkouts].
final class WorkoutMatching {
  const WorkoutMatching({required this.matches, required this.unmatched});

  /// One entry per planned session, in the order given.
  final List<WorkoutMatch> matches;

  /// Workouts that belong to no planned session, for example an extra bike
  /// ride.
  final List<HealthWorkout> unmatched;
}

/// The planned session kind a workout of [kind] can fulfil, or null for
/// kinds the plan never prescribes.
SessionKind? _plannedKindOf(WorkoutKind kind) => switch (kind) {
  WorkoutKind.run => SessionKind.run,
  WorkoutKind.strength => SessionKind.strength,
  WorkoutKind.other => null,
};

/// Pairs each of [planned] with at most one of [workouts].
///
/// Each workout fulfils at most one planned session. When several workouts
/// of the right day and kind compete, the longest wins, because it is the
/// main session and the shorter one is likely a warm-up or an extra; the
/// earlier start breaks a tie. Planned sessions are served in the order
/// given, so list them chronologically.
WorkoutMatching matchWorkouts(
  List<PlannedSession> planned,
  List<HealthWorkout> workouts,
) {
  final remaining = [...workouts];
  final matches = <WorkoutMatch>[];

  for (final session in planned) {
    final candidates = remaining
        .where(
          (w) =>
              _plannedKindOf(w.kind) == session.kind &&
              PlanDate.fromLocal(w.start) == session.date,
        )
        .toList();
    if (candidates.isEmpty) {
      matches.add(WorkoutMatch(planned: session));
      continue;
    }
    candidates.sort((a, b) {
      final byDuration = b.duration.compareTo(a.duration);
      return byDuration != 0 ? byDuration : a.start.compareTo(b.start);
    });
    final chosen = candidates.first;
    remaining.remove(chosen);
    matches.add(WorkoutMatch(planned: session, workout: chosen));
  }

  return WorkoutMatching(
    matches: List.unmodifiable(matches),
    unmatched: List.unmodifiable(remaining),
  );
}
