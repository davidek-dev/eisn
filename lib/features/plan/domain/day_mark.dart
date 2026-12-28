/// What a calendar shows about one day: a mark for each thing that is
/// planned or stored, and how it went. Pure Dart; the calendar widgets only
/// draw the marks.
library;

import 'day_plan.dart';
import 'exercise_dose.dart';
import 'plan_date.dart';
import 'training_session.dart';

/// What a [DayMark] stands for.
enum DayMarkKind {
  /// The planned run.
  run,

  /// The morning routine.
  routine,

  /// Stored sessions other than the planned run.
  other,
}

/// How a marked item went.
enum DayMarkStatus {
  /// Today or later, still open.
  planned,

  /// On a past day and neither done nor skipped.
  open,
  done,
  skipped,
}

/// One mark in a calendar cell. Compared by value.
final class DayMark {
  const DayMark(this.kind, this.status);

  final DayMarkKind kind;
  final DayMarkStatus status;

  @override
  bool operator ==(Object other) =>
      other is DayMark && other.kind == kind && other.status == status;

  @override
  int get hashCode => Object.hash(kind, status);

  @override
  String toString() => 'DayMark(${kind.name}, ${status.name})';
}

/// The marks of [day] in a fixed order: run, routine, other sessions. At
/// most one mark per kind; several other sessions share one, which counts as
/// done when all of them are.
///
/// [run] is the stored session that logs the planned run, [others] are the
/// remaining sessions, [checked] the ticked routine exercises and [skipped]
/// whether the run was logged as skipped.
List<DayMark> dayMarks({
  required DayPlan day,
  required PlanDate today,
  TrainingSession? run,
  List<TrainingSession> others = const [],
  Set<Exercise> checked = const {},
  bool skipped = false,
}) {
  final open = day.date.isBefore(today)
      ? DayMarkStatus.open
      : DayMarkStatus.planned;
  final routine = day.morningRoutine;
  return [
    if (day.runWalk != null)
      DayMark(
        DayMarkKind.run,
        run?.isCompleted ?? false
            ? DayMarkStatus.done
            : skipped
            ? DayMarkStatus.skipped
            : open,
      ),
    if (routine != null)
      DayMark(
        DayMarkKind.routine,
        routine.exercises.every((d) => checked.contains(d.exercise))
            ? DayMarkStatus.done
            : open,
      ),
    if (others.isNotEmpty)
      DayMark(
        DayMarkKind.other,
        others.every((s) => s.isCompleted) ? DayMarkStatus.done : open,
      ),
  ];
}
