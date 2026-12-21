import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:eisn/features/run/domain/plan_interval_plan.dart';
import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('interval maps to repeated run/walk segments', () {
    const interval = RunWalkInterval(
      repeats: 3,
      runSeconds: 60,
      walkSeconds: 120,
    );
    final plan = interval.toIntervalPlan();
    expect(plan.segments.length, 6);
    expect(plan.segments.first.phase, RunPhase.run);
    expect(plan.segments.first.duration, const Duration(seconds: 60));
    expect(plan.segments[1].phase, RunPhase.walk);
    expect(plan.totalDuration, Duration(seconds: interval.totalSeconds));
  });

  test('continuous run has no walk segment', () {
    const interval = RunWalkInterval(
      repeats: 1,
      runSeconds: 1800,
      walkSeconds: 0,
    );
    final plan = interval.toIntervalPlan();
    expect(plan.segments.length, 1);
    expect(plan.segments.single.phase, RunPhase.run);
  });

  test('every progression entry keeps its total time', () {
    for (final interval in [...mainRunProgression, ...easyRunProgression]) {
      expect(
        interval.toIntervalPlan().totalDuration,
        Duration(seconds: interval.totalSeconds),
      );
    }
  });

  test('session adds warm-up and cool-down walks, not the follow-up', () {
    final session = RunWalkSession(
      kind: RunWalkKind.main,
      interval: mainRunProgression.first,
    );
    final plan = session.toIntervalPlan();
    expect(plan.segments.first.phase, RunPhase.walk);
    expect(plan.segments.first.duration, const Duration(minutes: 5));
    expect(plan.segments.last.phase, RunPhase.walk);
    expect(
      plan.segments.last.duration,
      const Duration(minutes: 5, seconds: 120),
    );
    expect(
      plan.totalDuration,
      Duration(minutes: session.totalMinutes - session.followUpMinutes),
    );
  });

  test('no two walk segments follow each other', () {
    for (final kind in RunWalkKind.values) {
      for (final interval in [...mainRunProgression, ...easyRunProgression]) {
        final segments = RunWalkSession(
          kind: kind,
          interval: interval,
        ).toIntervalPlan().segments;
        for (var i = 1; i < segments.length; i++) {
          expect(
            segments[i].phase == segments[i - 1].phase,
            isFalse,
            reason: '$interval at $i',
          );
        }
      }
    }
  });
}
