import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final plan = IntervalPlan(const [
    IntervalSegment(RunPhase.run, Duration(seconds: 30)),
    IntervalSegment(RunPhase.walk, Duration(seconds: 10)),
    IntervalSegment(RunPhase.run, Duration(seconds: 20)),
  ]);

  test('startOf is the sum of the segments before', () {
    expect(plan.startOf(0), Duration.zero);
    expect(plan.startOf(1), const Duration(seconds: 30));
    expect(plan.startOf(2), const Duration(seconds: 40));
  });

  test('startOf rejects an index outside the plan', () {
    expect(() => plan.startOf(3), throwsRangeError);
    expect(() => plan.startOf(-1), throwsRangeError);
  });

  test('positionAt at startOf is the start of that segment', () {
    final pos = plan.positionAt(plan.startOf(1))!;
    expect(pos.segmentIndex, 1);
    expect(pos.remaining, const Duration(seconds: 10));
  });
}
