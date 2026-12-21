/// Goals, race results and where the training paces come from.
///
/// A goal (distance and target time) and a race result both carry a VDOT, so
/// they give training paces through the pace model in `pace_model.dart`
/// (Daniels and Gilbert, *Oxygen Power*, 1979; Daniels, *Daniels' Running
/// Formula*, 4th ed., 2021; see `docs/sources/daniels-vdot.md`).
///
/// After a reached goal [suggestNextGoal] proposes the next one. The size of
/// the step is a heuristic and an open decision, see `OD-13` in
/// `docs/sources/open-decisions.md`.
library;

import 'package:eisn/features/plan/domain/pace_model.dart';
import 'package:eisn/features/plan/domain/training_log.dart';

/// Race distances a goal or a result can have.
enum RaceDistance {
  fiveKm(5000),
  tenKm(10000),
  halfMarathon(21097.5),
  marathon(42195);

  const RaceDistance(this.meters);

  /// Official length in meters.
  final double meters;

  /// Granularity a suggested target time is rounded up to. Longer races get
  /// coarser targets so that a proposal reads like a real goal.
  Duration get targetStep => switch (this) {
    fiveKm || tenKm => const Duration(seconds: 10),
    halfMarathon || marathon => const Duration(minutes: 1),
  };
}

/// A finished race or test over [distance] in [time] on [date]. Immutable.
final class RaceResult {
  /// Throws [ArgumentError] if [time] is not positive.
  RaceResult({required this.distance, required this.time, required this.date}) {
    if (time <= Duration.zero) {
      throw ArgumentError.value(time, 'time', 'must be positive');
    }
  }

  final RaceDistance distance;
  final Duration time;
  final DateTime date;

  /// VDOT of this result.
  double get vdot => vdotFrom(distance.meters, _minutes(time));

  /// Training paces for [vdot].
  RunPaces get paces => RunPaces.fromVdot(vdot);

  @override
  bool operator ==(Object other) =>
      other is RaceResult &&
      other.distance == distance &&
      other.time == time &&
      other.date == date;

  @override
  int get hashCode => Object.hash(distance, time, date);
}

/// A target: [distance] in [targetTime]. Immutable.
final class RunningGoal {
  /// Throws [ArgumentError] if [targetTime] is not positive.
  RunningGoal({required this.distance, required this.targetTime}) {
    if (targetTime <= Duration.zero) {
      throw ArgumentError.value(targetTime, 'targetTime', 'must be positive');
    }
  }

  final RaceDistance distance;
  final Duration targetTime;

  /// VDOT needed for this goal.
  double get vdot => vdotFrom(distance.meters, _minutes(targetTime));

  /// Paces the pace model gives for the goal's [vdot].
  ///
  /// Not a sourced training prescription: neither the reference nor
  /// `docs/sources/daniels-vdot.md` covers training at goal paces. Used only
  /// by the optional [PaceSource.goal], pending open decision `OD-14`.
  RunPaces get paces => RunPaces.fromVdot(vdot);

  /// Whether [result] reaches this goal: same distance, at or under target.
  bool isReachedBy(RaceResult result) =>
      result.distance == distance && result.time <= targetTime;

  @override
  bool operator ==(Object other) =>
      other is RunningGoal &&
      other.distance == distance &&
      other.targetTime == targetTime;

  @override
  int get hashCode => Object.hash(distance, targetTime);
}

/// Where the training paces come from. The owner chooses.
///
/// [latestTest] is the default: the project reference sets paces by the
/// current test values, not by the wish target
/// (`tool/reference/plan_generator/build.py`, race-day pacing in the old
/// triathlon plan, so only an analogy).
enum PaceSource {
  /// Current fitness from the latest test. The default.
  latestTest,

  /// Current fitness from the latest race.
  latestRace,

  /// Paces for the goal's VDOT. An unsourced option that departs from the
  /// reference; pending open decision `OD-14`.
  goal,
}

/// Paces from the chosen [source], or null when that source has no data yet.
RunPaces? resolvePaces({
  required PaceSource source,
  RaceResult? latestTest,
  RaceResult? latestRace,
  RunningGoal? goal,
}) => switch (source) {
  PaceSource.latestTest => latestTest?.paces,
  PaceSource.latestRace => latestRace?.paces,
  PaceSource.goal => goal?.paces,
};

/// VDOT points a next goal is set above the VDOT just achieved.
///
/// Heuristic with no published source yet, so it is deliberately small
/// (about 1 % for fast runners to 4 % for slow runners off a race time, 2 to
/// 3 % at a 4:30 marathon). Open decision `OD-13`.
const double nextGoalVdotStep = 1.0;

/// Why [suggestNextGoal] gave no proposal.
enum NextGoalWithheldReason {
  /// The result is for another distance or slower than the goal.
  goalNotReached,

  /// The latest pain light is amber or red. A faster goal never overrides
  /// pain; only green (or no entry yet) allows a proposal.
  pain,
}

/// Result of [suggestNextGoal].
sealed class NextGoalOutcome {
  const NextGoalOutcome();
}

/// A proposal. The owner confirms it before the plan engine uses it.
final class NextGoalSuggested extends NextGoalOutcome {
  const NextGoalSuggested({
    required this.goal,
    required this.basis,
    required this.vdotStep,
    required this.timeSaved,
  });

  /// The proposed goal, same distance as [basis].
  final RunningGoal goal;

  /// The result the proposal is built on.
  final RaceResult basis;

  /// VDOT points above the VDOT of [basis].
  final double vdotStep;

  /// How much faster [goal] is than [basis].
  final Duration timeSaved;
}

/// No proposal, with the [reason].
final class NextGoalWithheld extends NextGoalOutcome {
  const NextGoalWithheld(this.reason);

  final NextGoalWithheldReason reason;
}

/// Proposes the next goal after [result], which should reach [reached].
///
/// The target is the equivalent time for the achieved VDOT plus
/// [nextGoalVdotStep], rounded up to [RaceDistance.targetStep] and always
/// strictly faster than the result. It is only a proposal: weekly volume
/// (max +10 %), deload weeks and the pain traffic light stay with the rule
/// engine. An amber or red [latestPain] withholds the proposal (conservative
/// reading of "3-4 or getting worse: stop" in
/// `docs/sources/pain-traffic-light.md`); only green or null (no entry yet)
/// may get one. [latestPain] is required so no caller can forget it.
///
/// If rounding up would not leave the target faster than the result, the
/// fallback is one [RaceDistance.targetStep] under the result. That can be
/// more than +1 VDOT and may be off the rounding grid when the result itself
/// is.
NextGoalOutcome suggestNextGoal({
  required RunningGoal reached,
  required RaceResult result,
  required PainLevel? latestPain,
}) {
  if (latestPain != null && latestPain != PainLevel.green) {
    return const NextGoalWithheld(NextGoalWithheldReason.pain);
  }
  if (!reached.isReachedBy(result)) {
    return const NextGoalWithheld(NextGoalWithheldReason.goalNotReached);
  }
  final step = result.distance.targetStep;
  final stepSeconds = step.inSeconds;
  final targetMinutes = raceTimeMinutes(
    result.vdot + nextGoalVdotStep,
    result.distance.meters,
  );
  final targetSeconds = (targetMinutes * 60 / stepSeconds).ceil() * stepSeconds;
  var target = Duration(seconds: targetSeconds);
  if (target >= result.time) {
    target = result.time - step;
  }
  return NextGoalSuggested(
    goal: RunningGoal(distance: result.distance, targetTime: target),
    basis: result,
    vdotStep: nextGoalVdotStep,
    timeSaved: result.time - target,
  );
}

double _minutes(Duration d) =>
    d.inMicroseconds / Duration.microsecondsPerMinute;
