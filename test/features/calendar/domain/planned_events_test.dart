import 'package:eisn/features/calendar/domain/planned_event.dart';
import 'package:eisn/features/calendar/domain/planned_events.dart';
import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../plan/test_plan_settings.dart';

void main() {
  // Monday 21.12.2026. Runs on Tue, Wed, Thu, Sat, Sun.
  final monday = PlanDate(2026, 12, 21);

  List<DayPlan> days(PlanDate from) => [
    for (var i = 0; i < syncWindowDays; i++)
      dayPlanFor(from.addDays(i), testPlanSettings),
  ];

  List<PlannedEvent> planned({
    List<TrainingSession> sessions = const [],
    Set<PlanDate> skipped = const {},
    int startMinutes = 420,
  }) => plannedEventsFor(
    from: monday,
    days: days(monday),
    sessions: sessions,
    skippedRuns: skipped,
    startMinutes: startMinutes,
    runTitle: (run) => 'run ${run.totalMinutes}',
  );

  test('gives one event per run day and none for rest days', () {
    final events = plannedEventsFor(
      from: monday,
      days: days(monday),
      sessions: const [],
      skippedRuns: const {},
      startMinutes: 420,
      runTitle: (run) => 'run',
    );
    expect(events.map((e) => e.key), [
      '2026-12-22:run',
      '2026-12-23:run',
      '2026-12-24:run',
      '2026-12-26:run',
      '2026-12-27:run',
    ]);
    expect(events.first.start, DateTime(2026, 12, 22, 7));
    expect(
      events.first.end.difference(events.first.start).inMinutes,
      greaterThan(0),
    );
  });

  test('uses the chosen start time', () {
    final events = planned(startMinutes: 18 * 60 + 30);
    expect(events.first.start, DateTime(2026, 12, 22, 18, 30));
  });

  test('skips skipped runs and runs logged as done', () {
    final done = TrainingSession(
      id: 1,
      scheduledAt: DateTime(2026, 12, 23),
      kind: SessionKind.run,
      title: 'run',
      completedAt: DateTime(2026, 12, 23, 8),
    );
    final events = planned(skipped: {PlanDate(2026, 12, 22)}, sessions: [done]);
    final keys = events.map((e) => e.key).toList();
    expect(keys, isNot(contains('2026-12-22:run')));
    expect(keys, isNot(contains('2026-12-23:run')));
    expect(keys, contains('2026-12-24:run'));
  });

  test('adds strength sessions with their minutes or 45', () {
    final events = planned(
      sessions: [
        TrainingSession(
          id: 5,
          scheduledAt: DateTime(2026, 12, 25),
          kind: SessionKind.strength,
          title: 'legs',
          plannedMinutes: 60,
        ),
        TrainingSession(
          id: 6,
          scheduledAt: DateTime(2026, 12, 25, 18),
          kind: SessionKind.strength,
          title: 'upper',
        ),
        TrainingSession(
          id: 7,
          scheduledAt: DateTime(2026, 12, 26),
          kind: SessionKind.strength,
          title: 'done',
          completedAt: DateTime(2026, 12, 26, 9),
        ),
        TrainingSession(
          id: 8,
          scheduledAt: DateTime(2026, 12, 28),
          kind: SessionKind.strength,
          title: 'outside the window',
        ),
      ],
    );
    final legs = events.firstWhere((e) => e.key == 'session:5');
    expect(legs.start, DateTime(2026, 12, 25, 7));
    expect(legs.end, DateTime(2026, 12, 25, 8));
    final upper = events.firstWhere((e) => e.key == 'session:6');
    expect(upper.start, DateTime(2026, 12, 25, 18));
    expect(upper.end, DateTime(2026, 12, 25, 18, 45));
    expect(events.any((e) => e.key == 'session:7'), isFalse);
    expect(events.any((e) => e.key == 'session:8'), isFalse);
  });

  test('is sorted by start time', () {
    final events = planned();
    final starts = [for (final e in events) e.start];
    expect(starts, [...starts]..sort());
  });
}
