import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/plan_changes.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_plan_settings.dart';

void main() {
  // Monday 21.12.2026, a whole week inside the plan.
  final monday = PlanDate(2026, 12, 21);
  final week = dayPlansForWeek(monday, testPlanSettings);
  final runDay = week.firstWhere((d) => d.runWalk != null).date;
  final restDay = week.firstWhere((d) => d.runWalk == null).date;

  test('a move swaps two days and keeps the volume of the week', () {
    final changes = PlanChanges.none.swap(runDay, restDay);
    final settings = testPlanSettings.withChanges(changes);
    final moved = dayPlansForWeek(monday, settings);

    DayPlan on(List<DayPlan> days, PlanDate day) =>
        days.firstWhere((d) => d.date == day);
    expect(on(moved, restDay).runWalk, on(week, runDay).runWalk);
    expect(on(moved, runDay).runWalk, isNull);
    int volume(List<DayPlan> days) =>
        days.fold(0, (s, d) => s + (d.runWalk?.totalMinutes ?? 0));
    expect(volume(moved), volume(week));
    // One day and the whole week agree.
    for (final day in moved) {
      final single = dayPlanFor(day.date, settings);
      expect(single.runWalk, day.runWalk);
      expect(single.date, day.date);
    }
  });

  test('moving back leaves no change', () {
    final there = PlanChanges.none.swap(runDay, restDay);
    expect(there.swap(restDay, runDay).isEmpty, isTrue);
  });

  test('a day never moves into another week', () {
    expect(
      () => PlanChanges.none.swap(monday, monday.addDays(7)),
      throwsArgumentError,
    );
  });

  test('shorter halves the intervals and moves along', () {
    const run = RunWalkSession(
      kind: RunWalkKind.main,
      interval: RunWalkInterval(repeats: 8, runSeconds: 60, walkSeconds: 120),
    );
    expect(shorterRun(run).interval.repeats, 4);
    expect(shorterRun(run).totalMinutes, lessThan(run.totalMinutes));
    const long = RunWalkSession(
      kind: RunWalkKind.main,
      interval: RunWalkInterval(repeats: 1, runSeconds: 1500, walkSeconds: 0),
    );
    expect(shorterRun(long).interval.runSeconds, 720);

    final changes = PlanChanges.none
        .withShorter(runDay, shorter: true)
        .swap(runDay, restDay);
    expect(changes.shorter, {restDay});
  });

  test('is read back as it was written, damage counts as no change', () {
    final changes = PlanChanges.none
        .swap(runDay, restDay)
        .withShorter(runDay, shorter: true);
    expect(PlanChanges.decode(changes.encode()), changes);
    expect(PlanChanges.decode('{"moved": 3'), PlanChanges.none);
    expect(PlanChanges.decode(null), PlanChanges.none);
  });
}
