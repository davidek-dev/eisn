/// Changes the owner made to single days of the plan: a training moved to
/// another day of the same week, or made shorter.
///
/// The plan engine still computes every day by its own rules. The changes
/// only say which computed day is shown where, so the weekly volume never
/// grows by moving (a move swaps two days of one week) and shrinks by
/// shortening.
library;

import 'dart:convert';

import 'plan_date.dart';
import 'run_walk_plan.dart';

final class PlanChanges {
  const PlanChanges({this.moved = const {}, this.shorter = const {}});

  /// For a day, the day whose training it shows instead of its own.
  final Map<PlanDate, PlanDate> moved;

  /// Days whose run is cut to about half of its intervals.
  final Set<PlanDate> shorter;

  static const none = PlanChanges();

  bool get isEmpty => moved.isEmpty && shorter.isEmpty;

  /// The computed day that [day] shows.
  PlanDate sourceOf(PlanDate day) => moved[day] ?? day;

  /// Swaps the trainings of [a] and [b]. Throws [ArgumentError] when they
  /// are not in the same week: a run moved into another week would change
  /// the load of both.
  PlanChanges swap(PlanDate a, PlanDate b) {
    if (a.addDays(1 - a.weekday) != b.addDays(1 - b.weekday)) {
      throw ArgumentError('$a and $b are not in the same week');
    }
    final next = {...moved, a: sourceOf(b), b: sourceOf(a)}
      ..removeWhere((day, source) => day == source);
    // "Shorter" belongs to the training, so it moves along.
    final cut = {
      for (final d in shorter)
        d == a
            ? b
            : d == b
            ? a
            : d,
    };
    return PlanChanges(moved: next, shorter: cut);
  }

  PlanChanges withShorter(PlanDate day, {required bool shorter}) => PlanChanges(
    moved: moved,
    shorter: {
      for (final d in this.shorter)
        if (d != day) d,
      if (shorter) day,
    },
  );

  String encode() => jsonEncode({
    'moved': {for (final e in moved.entries) '${e.key}': '${e.value}'},
    'shorter': [for (final d in shorter) '$d'],
  });

  /// Reads what [encode] wrote. Anything unreadable counts as no change, so
  /// a damaged value can never hide the plan.
  static PlanChanges decode(String? source) {
    if (source == null) return none;
    try {
      final json = jsonDecode(source) as Map<String, Object?>;
      return PlanChanges(
        moved: {
          for (final e in (json['moved']! as Map<String, Object?>).entries)
            PlanDate.parse(e.key): PlanDate.parse(e.value! as String),
        },
        shorter: {
          for (final d in json['shorter']! as List<Object?>)
            PlanDate.parse(d! as String),
        },
      );
    } on Object {
      return none;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is PlanChanges && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// [session] with about half of its running: half the intervals, never fewer
/// than two, or half the time of a single long block. Warm-up and cool-down
/// stay. Returns [session] itself when it is too short to cut.
RunWalkSession shorterRun(RunWalkSession session) {
  final i = session.interval;
  if (i.repeats <= 2) {
    final half = i.runSeconds ~/ 120 * 60;
    if (i.repeats != 1 || half < 60) return session;
    return RunWalkSession(
      kind: session.kind,
      interval: RunWalkInterval(
        repeats: 1,
        runSeconds: half,
        walkSeconds: i.walkSeconds,
      ),
    );
  }
  return RunWalkSession(
    kind: session.kind,
    interval: RunWalkInterval(
      repeats: i.repeats ~/ 2 < 2 ? 2 : i.repeats ~/ 2,
      runSeconds: i.runSeconds,
      walkSeconds: i.walkSeconds,
    ),
  );
}
