/// The goals of eisn.: ladders whose steps get harder with every metal, and
/// goals that happen only once.
///
/// Steps count totals, so a break or a rest day never takes anything away.
/// Nothing here rewards training through pain or skipping rest; stopping
/// because of pain has a goal of its own ("good call"), and only once, so
/// nobody collects it.
library;

enum Metal { kupfr, bronz, silbr, gold, eisn }

/// One step of a ladder: from [amount] on it is reached.
final class GoalStep {
  const GoalStep(this.metal, this.amount);

  final Metal metal;
  final double amount;
}

/// A ladder or a single goal.
enum Goal {
  /// Longest run in kilometres. The last step is a long distance triathlon
  /// and needs swimming and riding, which the app does not record yet.
  distance([
    GoalStep(Metal.kupfr, 5),
    GoalStep(Metal.bronz, 10),
    GoalStep(Metal.silbr, 21.0975),
    GoalStep(Metal.gold, 42.195),
    GoalStep(Metal.eisn, 226),
  ]),
  runs([
    GoalStep(Metal.kupfr, 10),
    GoalStep(Metal.bronz, 50),
    GoalStep(Metal.silbr, 100),
    GoalStep(Metal.gold, 300),
    GoalStep(Metal.eisn, 1000),
  ]),

  /// Weeks with at least one training.
  weeks([
    GoalStep(Metal.kupfr, 3),
    GoalStep(Metal.bronz, 12),
    GoalStep(Metal.silbr, 26),
    GoalStep(Metal.gold, 52),
    GoalStep(Metal.eisn, 104),
  ]),

  /// Longest running without a walking break, in minutes.
  nonStop([
    GoalStep(Metal.kupfr, 5),
    GoalStep(Metal.bronz, 30),
    GoalStep(Metal.silbr, 60),
    GoalStep(Metal.gold, 120),
  ]),

  /// All kilometres together, as the crow flies from Hamburg.
  places([
    GoalStep(Metal.bronz, 58),
    GoalStep(Metal.silbr, 255),
    GoalStep(Metal.gold, 1309),
    GoalStep(Metal.eisn, 6130),
  ]),
  newWays([
    GoalStep(Metal.kupfr, 3),
    GoalStep(Metal.bronz, 10),
    GoalStep(Metal.silbr, 25),
  ]),
  sameLoop([
    GoalStep(Metal.kupfr, 3),
    GoalStep(Metal.bronz, 10),
    GoalStep(Metal.silbr, 25),
    GoalStep(Metal.gold, 50),
  ]),
  afterDark([
    GoalStep(Metal.kupfr, 1),
    GoalStep(Metal.bronz, 10),
    GoalStep(Metal.silbr, 25),
  ]),
  beforeSunrise([
    GoalStep(Metal.kupfr, 1),
    GoalStep(Metal.bronz, 10),
    GoalStep(Metal.silbr, 25),
  ]),
  routine([
    GoalStep(Metal.kupfr, 10),
    GoalStep(Metal.bronz, 55),
    GoalStep(Metal.silbr, 105),
  ]),
  hours([
    GoalStep(Metal.bronz, 10),
    GoalStep(Metal.silbr, 24),
    GoalStep(Metal.gold, 100),
  ]),

  /// Seconds per kilometre between the fastest and slowest interval of a
  /// run. Smaller is better.
  likeAClock([
    GoalStep(Metal.kupfr, 6),
    GoalStep(Metal.bronz, 4),
    GoalStep(Metal.silbr, 2),
  ], smallerIsBetter: true),

  /// Runs after a night that felt good.
  wellRested([
    GoalStep(Metal.kupfr, 10),
    GoalStep(Metal.bronz, 50),
    GoalStep(Metal.silbr, 100),
  ]),
  firstRun([GoalStep(Metal.kupfr, 1)]),
  goodCall([GoalStep(Metal.kupfr, 1)]),
  fullWeek([GoalStep(Metal.kupfr, 1)]),
  comeback([GoalStep(Metal.kupfr, 1)]),
  newYear([GoalStep(Metal.bronz, 1)]),
  fasterAtTheEnd([GoalStep(Metal.bronz, 1)]);

  const Goal(this.steps, {this.smallerIsBetter = false});

  final List<GoalStep> steps;
  final bool smallerIsBetter;

  bool get isLadder => steps.length > 1;
}

/// How far a goal is. Immutable.
final class GoalProgress {
  const GoalProgress(this.goal, this.amount);

  final Goal goal;

  /// What was reached so far, in the unit of the goal. Null when there is
  /// nothing to measure yet.
  final double? amount;

  /// Number of steps reached.
  int get reached {
    final amount = this.amount;
    if (amount == null) return 0;
    return goal.steps
        .where(
          (s) => goal.smallerIsBetter
              ? amount <= s.amount
              : amount >= s.amount - 1e-6,
        )
        .length;
  }

  GoalStep? get next =>
      reached < goal.steps.length ? goal.steps[reached] : null;

  /// Share of the way to the next step, 0 to 1.
  double get share {
    final next = this.next;
    final amount = this.amount;
    if (next == null) return 1;
    if (amount == null || amount <= 0) return 0;
    return goal.smallerIsBetter
        ? (next.amount / amount).clamp(0.0, 1.0)
        : (amount / next.amount).clamp(0.0, 1.0);
  }

  /// Ids of the reached steps, stable, for remembering what was shown.
  Set<String> get reachedIds => {
    for (final s in goal.steps.take(reached)) '${goal.name}.${s.metal.name}',
  };
}
