import 'package:eisn/features/plan/domain/day_mark.dart';
import 'package:eisn/features/plan/domain/day_plan.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_plan_settings.dart';

void main() {
  final tuesday = PlanDate(2026, 12, 15);
  final thursday = PlanDate(2026, 12, 17);
  final friday = PlanDate(2026, 12, 18);
  DayPlan plan(PlanDate day) => dayPlanFor(day, testPlanSettings);

  TrainingSession session(SessionKind kind, {bool done = false}) =>
      TrainingSession(
        id: 1,
        scheduledAt: DateTime(2026, 12, 15),
        kind: kind,
        title: kind.name,
        completedAt: done ? DateTime(2026, 12, 15, 8) : null,
      );

  test('a run is planned today, open afterwards, done or skipped', () {
    expect(dayMarks(day: plan(thursday), today: thursday), const [
      DayMark(DayMarkKind.run, DayMarkStatus.planned),
    ]);
    expect(dayMarks(day: plan(tuesday), today: thursday), const [
      DayMark(DayMarkKind.run, DayMarkStatus.open),
    ]);
    expect(
      dayMarks(day: plan(tuesday), today: thursday, skipped: true),
      const [DayMark(DayMarkKind.run, DayMarkStatus.skipped)],
    );
    // Done wins over an older skip.
    expect(
      dayMarks(
        day: plan(tuesday),
        today: thursday,
        skipped: true,
        run: session(SessionKind.run, done: true),
      ),
      const [DayMark(DayMarkKind.run, DayMarkStatus.done)],
    );
  });

  test('the routine is done only with every exercise', () {
    final day = plan(friday);
    final all = {for (final d in day.morningRoutine!.exercises) d.exercise};
    expect(
      dayMarks(day: day, today: friday, checked: {all.first}),
      const [DayMark(DayMarkKind.routine, DayMarkStatus.planned)],
    );
    expect(dayMarks(day: day, today: friday, checked: all), const [
      DayMark(DayMarkKind.routine, DayMarkStatus.done),
    ]);
  });

  test('other sessions share one mark', () {
    final marks = dayMarks(
      day: plan(friday),
      today: friday,
      others: [
        session(SessionKind.strength, done: true),
        session(SessionKind.mobility),
      ],
    );
    expect(marks.last, const DayMark(DayMarkKind.other, DayMarkStatus.planned));
  });
}
