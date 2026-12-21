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

import 'dart:math' as math;

import 'exercise_dose.dart';
import 'plan_date.dart';
import 'run_walk_extension.dart';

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

/// What the plan does after a skipped run. Never raises the volume: no
/// source supports making up a missed run, and it would break the single
/// session limit (OD-2) and the weekly limit (OD-11). See
/// `docs/sources/weekly-volume.md`, "After a skipped run".
enum SkipAdaptation {
  /// The skipped session is repeated on the next run day. Every later run
  /// moves back by one run.
  repeat,

  /// The plan carries on unchanged: the skipped session is dropped and the
  /// next run day gets the session after it. Only when that session is not
  /// more than [skipCarryOnPercent] % longer than the longest run of the
  /// last [recentRunDays] days.
  carryOn,
}

/// Window for "the longest run of the last 30 days" (Frandsen 2025).
const int recentRunDays = 30;

/// A session may be at most 10 % longer than the longest recent run
/// (Frandsen 2025, `docs/sources/weekly-volume.md`).
const int skipCarryOnPercent = 10;

/// One day of the plan: a run, or a rest day when [session] is null.
final class RunWalkDay {
  const RunWalkDay(this.date, [this.session, this.skip]);

  /// The calendar day.
  final PlanDate date;

  /// The run of the day. On a skipped day this is the session that was
  /// skipped.
  final RunWalkSession? session;

  /// How the plan adapted after this run was skipped, or null when the day
  /// was not skipped.
  final SkipAdaptation? skip;

  bool get isRestDay => session == null;

  @override
  bool operator ==(Object other) =>
      other is RunWalkDay &&
      other.date == date &&
      other.session == session &&
      other.skip == skip;

  @override
  int get hashCode => Object.hash(date, session, skip);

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
/// [skipped] holds the run days the owner skipped. A skipped run is not
/// done, so by default the session is repeated on the next run day
/// ([SkipAdaptation.repeat]). Only when the next session of the same kind
/// (main after a main run, easy after an easy run) is at most 10 % longer
/// (run time) than the longest planned run not logged as skipped in the
/// last 30 days does the plan carry on ([SkipAdaptation.carryOn]). Skipped days that are not run
/// days are ignored. Never raises the volume to make up a skipped run.
///
/// [start] and [end] are calendar dates. Build them from the clock with
/// [PlanDate.fromLocal], which reads the local day even from a UTC time.
///
/// With an [extension] the plan goes on after the tables, week by week:
/// the last run day of a week is the long run, every other run day an easy
/// run, and the long run grows by at most 10 % a week up to the peak (see
/// `run_walk_extension.dart`). A skipped run is not made up there. Every
/// session is held to at most 10 % more run time than the longest run done
/// in the last 30 days. The plan has no day after [RunWalkExtension.endDate].
///
/// Throws [StateError] when the range needs more runs than a progression
/// holds and there is no [extension], or when it reaches past the end date
/// of the [extension]. The reference fails the same way and never extends
/// its tables.
List<RunWalkDay> generateRunWalkPlan({
  required PlanDate start,
  required PlanDate end,
  List<RunWalkInterval> mainProgression = mainRunProgression,
  List<RunWalkInterval> easyProgression = easyRunProgression,
  Set<int> runDays = referenceRunDays,
  Set<PlanDate> skipped = const {},
  RunWalkExtension? extension,
}) {
  final days = <RunWalkDay>[];
  var mainIndex = 0;
  var easyIndex = 0;
  var nextIsMain = true;
  // Run time in seconds of every run done, by date.
  final done = <(PlanDate, int)>[];
  PlanDate? extensionMonday;
  List<int> longRuns = const [];
  final lastRunDay = runDays.reduce(math.max);
  for (var date = start; !date.isAfter(end); date = date.addDays(1)) {
    if (extension != null && date.isAfter(extension.endDate)) {
      throw StateError(
        'The plan ended on ${extension.endDate}, $date is after.',
      );
    }
    if (!runDays.contains(date.weekday)) {
      days.add(RunWalkDay(date));
      continue;
    }
    if (extension != null &&
        (extensionMonday != null ||
            (nextIsMain
                ? mainIndex >= mainProgression.length
                : easyIndex >= easyProgression.length))) {
      if (extensionMonday == null) {
        extensionMonday = mondayOf(date);
        longRuns = extension.longRunSeconds(
          extensionMonday,
          firstWeek: extensionFirstWeekSeconds(done, date, runDays),
          firstWeekNumber: weeksBetween(start, extensionMonday),
        );
      }
      final week = extensionMonday.daysUntil(date) ~/ 7;
      final isLong = date.weekday == lastRunDay;
      var seconds = isLong
          ? longRuns[week]
          : RunWalkExtension.easySeconds(longRuns[week]);
      // OD-2: at most 10 % over the longest run done in the last 30 days.
      // After 30 days without a run there is nothing to compare with, so the
      // run is held to the first run of the reference tables.
      final longest = _longestRecent(done, date);
      seconds = math.min(
        seconds,
        longest > 0
            ? (longest + _roundSeconds) * (100 + skipCarryOnPercent) ~/ 100
            : mainRunProgression.first.repeats *
                  mainRunProgression.first.runSeconds,
      );
      // OD-1 and OD-11 after skipped runs: the seven days up to this run are
      // at most 10 % more run time than the most the runner did in any seven
      // days of the last 30. In a plan without skips this never binds.
      final peakWeek = _peakWeekRecent(done, date);
      if (peakWeek > 0) {
        final room =
            (peakWeek + 7 * _roundSeconds) * (100 + skipCarryOnPercent) ~/ 100 -
            _runSecondsBetween(done, date.addDays(-6), date.addDays(-1));
        seconds = math.min(seconds, math.max(room, _minExtensionRunSeconds));
      }
      final interval = _intervalFor(seconds);
      final session = RunWalkSession(
        kind: isLong ? RunWalkKind.main : RunWalkKind.easy,
        interval: interval,
      );
      SkipAdaptation? skip;
      if (skipped.contains(date)) {
        skip = SkipAdaptation.carryOn;
      } else {
        done.add((date, interval.repeats * interval.runSeconds));
      }
      days.add(RunWalkDay(date, session, skip));
      continue;
    }
    final session = nextIsMain
        ? RunWalkSession(
            kind: RunWalkKind.main,
            interval: _take(mainProgression, mainIndex, 'main', date),
          )
        : RunWalkSession(
            kind: RunWalkKind.easy,
            interval: _take(easyProgression, easyIndex, 'easy', date),
          );
    var advance = true;
    SkipAdaptation? skip;
    if (skipped.contains(date)) {
      // The next session of the skipped run's own kind: after a skipped main
      // run that is the next main run, not the shorter easy run between them.
      final next = nextIsMain
          ? _peek(mainProgression, mainIndex + 1)
          : _peek(easyProgression, easyIndex + 1);
      final longest = _longestRecent(done, date);
      final carryOn =
          next != null &&
          next.repeats * next.runSeconds * 100 <=
              longest * (100 + skipCarryOnPercent);
      skip = carryOn ? SkipAdaptation.carryOn : SkipAdaptation.repeat;
      advance = carryOn;
    } else {
      done.add((date, session.interval.repeats * session.interval.runSeconds));
    }
    if (advance) {
      if (nextIsMain) {
        mainIndex++;
      } else {
        easyIndex++;
      }
      nextIsMain = !nextIsMain;
    }
    days.add(RunWalkDay(date, session, skip));
  }
  return List.unmodifiable(days);
}

/// Shortest run of the extension, 3 min, so the weekly limit never leaves a
/// run day empty.
const int _minExtensionRunSeconds = 180;

/// Run times of the extension are whole multiples of this, so a session
/// reads "3 x 465 s", not "3 x 474 s".
const int _roundSeconds = 15;

/// The most run seconds in any seven days ending in the [recentRunDays]
/// days before [date], counting only runs done.
int _peakWeekRecent(List<(PlanDate, int)> done, PlanDate date) {
  var most = 0;
  for (var i = 1; i <= recentRunDays; i++) {
    final end = date.addDays(-i);
    final week = _runSecondsBetween(done, end.addDays(-6), end);
    if (week > most) most = week;
  }
  return most;
}

/// The run time of the long run in the first week of the extension, which
/// starts with the run on [firstRun]; [done] are the reference runs before
/// it.
///
/// The reference weeks alternate long and short runs, the extension has one
/// long run and easy runs, so the two do not line up. This is the highest
/// long run (down to the first reference run) for which, with the long run
/// growing by 10 % in the second week, the seven days up to each of the
/// first two weeks' runs, and the two calendar weeks themselves, are at
/// most 10 % more than the seven days a week before.
int extensionFirstWeekSeconds(
  List<(PlanDate, int)> done,
  PlanDate firstRun,
  Set<int> runDays,
) {
  final lastRunDay = runDays.reduce(math.max);
  final monday = mondayOf(firstRun);
  final limit = (referenceLongRunSeconds * maxWeeklyGrowth).floor();
  const floor = referenceFirstRunSeconds;

  // [longs] is the long run of each of the first weeks.
  bool check(List<int> longs) {
    final all = [...done];
    final extension = <PlanDate>[];
    for (
      var day = firstRun;
      day.isBefore(monday.addDays(7 * longs.length));
      day = day.addDays(1)
    ) {
      if (!runDays.contains(day.weekday)) continue;
      final long = longs[monday.daysUntil(day) ~/ 7];
      final seconds = realizedRunSeconds(
        day.weekday == lastRunDay ? long : RunWalkExtension.easySeconds(long),
      );
      all.add((day, seconds));
      extension.add(day);
    }
    // The reference weeks are not held to the limit (OD-1, OD-2). Where
    // they alone are above it, the extension cannot help and is not blamed.
    bool within(int now, int before, int reference) =>
        before == 0 ||
        now <= before * (100 + skipCarryOnPercent) ~/ 100 ||
        reference > before * (100 + skipCarryOnPercent) ~/ 100;
    // Seven days are compared with the most done in any seven days of the
    // last 30, not with the seven days before: the reference weeks alternate
    // long and short runs, so a window of them is not a baseline.
    for (final day in extension) {
      final most = _peakWeekRecent(all, day);
      if (!within(
        _runSecondsBetween(all, day.addDays(-6), day),
        most,
        _runSecondsBetween(done, day.addDays(-6), day),
      )) {
        return false;
      }
    }
    int week(List<(PlanDate, int)> runs, int index) => _runSecondsBetween(
      runs,
      monday.addDays(7 * index),
      monday.addDays(7 * index + 6),
    );
    if (!within(week(all, 0), week(all, -1), week(done, 0))) return false;
    var most = week(all, 0);
    for (var i = 1; i < longs.length; i++) {
      if (!within(week(all, i), most, 0)) return false;
      most = math.max(most, week(all, i));
    }
    return true;
  }

  // The second week grows, or is a deload week and the third grows.
  bool fits(int firstWeek) {
    final grown = (firstWeek * maxWeeklyGrowth).floor();
    return check([firstWeek, grown]) &&
        check([firstWeek, (firstWeek * deloadShare).floor(), grown]);
  }

  if (!fits(floor)) return floor;
  var low = floor;
  var high = limit;
  while (low < high) {
    final middle = (low + high + 1) ~/ 2;
    if (fits(middle)) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }
  return low;
}

/// Run seconds of the runs done from [from] to [to], both inclusive.
int _runSecondsBetween(List<(PlanDate, int)> done, PlanDate from, PlanDate to) {
  var total = 0;
  for (final (day, seconds) in done) {
    if (!day.isBefore(from) && !day.isAfter(to)) total += seconds;
  }
  return total;
}

/// Longest block without a break in a run/walk session of the extension,
/// 10 min; longer runs are split into blocks of at most this length.
const int _maxBlockSeconds = 600;

/// Walk between two blocks of the extension, 3 min (NHS Couch to 5K weeks 5
/// and 6 walk 3 min between runs of 5 to 10 min).
const int _blockWalkSeconds = 180;

/// A run from 30 min on has no walk break, as the last weeks of the NHS
/// Couch to 5K.
const int _continuousSeconds = 1800;

/// The session shape for [seconds] of running: blocks of at most 10 min with
/// a 3 min walk, or one run without a break from 30 min. Never more run time
/// than [seconds].
RunWalkInterval _intervalFor(int seconds) {
  if (seconds >= _continuousSeconds) {
    return RunWalkInterval(
      repeats: 1,
      runSeconds: seconds ~/ _roundSeconds * _roundSeconds,
      walkSeconds: 0,
    );
  }
  final blocks = (seconds / _maxBlockSeconds).ceil();
  return RunWalkInterval(
    repeats: blocks,
    runSeconds: seconds ~/ blocks ~/ _roundSeconds * _roundSeconds,
    walkSeconds: _blockWalkSeconds,
  );
}

/// The run time the session for [seconds] really has: the rounding of
/// [_intervalFor] taken into account.
int realizedRunSeconds(int seconds) {
  final interval = _intervalFor(seconds);
  return interval.repeats * interval.runSeconds;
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

/// The interval at [index], or null when the table has no such entry.
RunWalkInterval? _peek(List<RunWalkInterval> progression, int index) =>
    index < progression.length ? progression[index] : null;

/// Longest run time in seconds among the runs done in the [recentRunDays]
/// days up to [date], or 0 when there is none.
int _longestRecent(List<(PlanDate, int)> done, PlanDate date) {
  final from = date.addDays(-recentRunDays);
  var longest = 0;
  for (final (day, seconds) in done) {
    if (!day.isBefore(from) && seconds > longest) longest = seconds;
  }
  return longest;
}
