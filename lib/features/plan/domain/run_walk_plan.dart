/// Run/walk restart plan: main run and easy run alternate, Friday is rest.
///
/// Ported from `tool/reference/plan_generator/mk.py` (plan 18.11. to
/// 01.12.2026). The run/walk method follows Galloway, *The Run-Walk-Run
/// Method* (2016); the intervals themselves are the reference's numbers
/// and have no published source. Evidence and gaps (6 run days a week,
/// week-over-week and single-session progression) are in
/// `docs/sources/run-walk-progression.md`, `docs/sources/weekly-volume.md`
/// and `docs/sources/open-decisions.md` (OD-1, OD-2, OD-4, OD-7).
library;

import 'exercise_dose.dart';
import 'plan_date.dart';

/// One run/walk block: [repeats] times run [runSeconds], then walk
/// [walkSeconds].
final class RunWalkInterval {
  const RunWalkInterval({
    required this.repeats,
    required this.runSeconds,
    required this.walkSeconds,
  });

  final int repeats;
  final int runSeconds;
  final int walkSeconds;

  int get totalSeconds => repeats * (runSeconds + walkSeconds);

  @override
  bool operator ==(Object other) =>
      other is RunWalkInterval &&
      other.repeats == repeats &&
      other.runSeconds == runSeconds &&
      other.walkSeconds == walkSeconds;

  @override
  int get hashCode => Object.hash(repeats, runSeconds, walkSeconds);

  @override
  String toString() => '$repeats x (${runSeconds}s run / ${walkSeconds}s walk)';
}

/// Main runs in order, `H` in `mk.py`.
const List<RunWalkInterval> mainRunProgression = [
  RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
  RunWalkInterval(repeats: 8, runSeconds: 60, walkSeconds: 120),
  RunWalkInterval(repeats: 8, runSeconds: 90, walkSeconds: 120),
  RunWalkInterval(repeats: 8, runSeconds: 90, walkSeconds: 90),
  RunWalkInterval(repeats: 6, runSeconds: 120, walkSeconds: 120),
  RunWalkInterval(repeats: 7, runSeconds: 120, walkSeconds: 120),
];

/// Easy runs in order, `L` in `mk.py`.
const List<RunWalkInterval> easyRunProgression = [
  RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120),
  RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120),
  RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
  RunWalkInterval(repeats: 6, runSeconds: 60, walkSeconds: 120),
  RunWalkInterval(repeats: 5, runSeconds: 90, walkSeconds: 120),
  RunWalkInterval(repeats: 6, runSeconds: 90, walkSeconds: 120),
];

/// Main run or easy run.
enum RunWalkKind { main, easy }

/// What follows the cool-down walk.
enum FollowUpKind {
  /// After a main run: calf and hip flexor stretches.
  stretching,

  /// After an easy run: short runner strength block.
  runnerStrength,
}

const _stretching = [
  ExerciseDose(exercise: Exercise.calfStretchWall, sets: 2, holdSeconds: 30),
  ExerciseDose(
    exercise: Exercise.kneelingHipFlexorStretch,
    sets: 2,
    holdSeconds: 30,
    perSide: true,
  ),
];

const _runnerStrength = [
  ExerciseDose(exercise: Exercise.calfRaise, sets: 2, reps: 15),
  ExerciseDose(exercise: Exercise.gluteBridge, sets: 2, reps: 12),
  ExerciseDose(
    exercise: Exercise.singleLegStand,
    sets: 2,
    holdSeconds: 30,
    perSide: true,
  ),
];

/// One run/walk session: brisk walk, intervals, walk, follow-up.
final class RunWalkSession {
  const RunWalkSession({required this.kind, required this.interval});

  final RunWalkKind kind;
  final RunWalkInterval interval;

  int get warmUpWalkMinutes => 5;
  int get coolDownWalkMinutes => 5;
  int get followUpMinutes => 5;

  FollowUpKind get followUp => switch (kind) {
    RunWalkKind.main => FollowUpKind.stretching,
    RunWalkKind.easy => FollowUpKind.runnerStrength,
  };

  List<ExerciseDose> get followUpExercises => switch (followUp) {
    FollowUpKind.stretching => _stretching,
    FollowUpKind.runnerStrength => _runnerStrength,
  };

  /// Planned duration. The interval block is floored to whole minutes
  /// before adding, as `mk.py` does (`n*(a+b)//60`).
  int get totalMinutes =>
      warmUpWalkMinutes +
      interval.totalSeconds ~/ 60 +
      coolDownWalkMinutes +
      followUpMinutes;

  @override
  bool operator ==(Object other) =>
      other is RunWalkSession &&
      other.kind == kind &&
      other.interval == interval;

  @override
  int get hashCode => Object.hash(kind, interval);

  @override
  String toString() => 'RunWalkSession(${kind.name}, $interval)';
}

/// One day of the plan: a run, or a rest day when [session] is null.
final class RunWalkDay {
  const RunWalkDay(this.date, [this.session]);

  /// The calendar day.
  final PlanDate date;
  final RunWalkSession? session;

  bool get isRestDay => session == null;

  @override
  bool operator ==(Object other) =>
      other is RunWalkDay && other.date == date && other.session == session;

  @override
  int get hashCode => Object.hash(date, session);

  @override
  String toString() =>
      'RunWalkDay($date, '
      '${session ?? 'rest'})';
}

/// The reference's run days: every weekday except Friday.
const Set<int> referenceRunDays = {
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.saturday,
  DateTime.sunday,
};

/// Builds the plan for every day from [start] to [end], both inclusive.
///
/// By default Friday is a rest day and every other day has a run, as in
/// the reference. [runDays] replaces that rule with the weekdays
/// ([DateTime.monday] to [DateTime.sunday]) that have a run, the plan
/// setting proposed in OD-4 (`docs/sources/open-decisions.md`). Main and
/// easy runs alternate, starting with a main run, and rest days do not
/// break the alternation. Each run takes the next entry of
/// [mainProgression] or [easyProgression].
///
/// [start] and [end] are calendar dates. Build them from the clock with
/// [PlanDate.fromLocal], which reads the local day even from a UTC time.
///
/// Throws [StateError] when the range needs more runs than a progression
/// holds. The reference fails the same way and never extends its tables.
List<RunWalkDay> generateRunWalkPlan({
  required PlanDate start,
  required PlanDate end,
  List<RunWalkInterval> mainProgression = mainRunProgression,
  List<RunWalkInterval> easyProgression = easyRunProgression,
  Set<int> runDays = referenceRunDays,
}) {
  final days = <RunWalkDay>[];
  var mainIndex = 0;
  var easyIndex = 0;
  var nextIsMain = true;
  for (var date = start; !date.isAfter(end); date = date.addDays(1)) {
    if (!runDays.contains(date.weekday)) {
      days.add(RunWalkDay(date));
      continue;
    }
    final RunWalkSession session;
    if (nextIsMain) {
      session = RunWalkSession(
        kind: RunWalkKind.main,
        interval: _take(mainProgression, mainIndex++, 'main', date),
      );
    } else {
      session = RunWalkSession(
        kind: RunWalkKind.easy,
        interval: _take(easyProgression, easyIndex++, 'easy', date),
      );
    }
    nextIsMain = !nextIsMain;
    days.add(RunWalkDay(date, session));
  }
  return List.unmodifiable(days);
}

RunWalkInterval _take(
  List<RunWalkInterval> progression,
  int index,
  String name,
  PlanDate date,
) {
  if (index >= progression.length) {
    throw StateError(
      'The $name progression has ${progression.length} entries, '
      'run ${index + 1} on $date '
      'has none.',
    );
  }
  return progression[index];
}
