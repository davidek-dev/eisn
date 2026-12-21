import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tuesday 15.12.2026, every day but Friday, as the reference.
  final start = PlanDate(2026, 12, 15);

  List<RunWalkDay> plan({
    Set<PlanDate> skipped = const {},
    int days = 10,
    List<RunWalkInterval>? main,
    List<RunWalkInterval>? easy,
  }) => generateRunWalkPlan(
    start: start,
    end: start.addDays(days - 1),
    skipped: skipped,
    mainProgression: main ?? mainRunProgression,
    easyProgression: easy ?? easyRunProgression,
  );

  List<RunWalkSession> sessions(List<RunWalkDay> days) => [
    for (final d in days)
      if (d.session != null) d.session!,
  ];

  test('without skips the plan is the reference plan', () {
    expect(plan(), generateRunWalkPlan(start: start, end: start.addDays(9)));
    expect(plan().every((d) => d.skip == null), isTrue);
  });

  test('skipping the first run repeats it on the next run day', () {
    final days = plan(skipped: {start});

    expect(days[0].skip, SkipAdaptation.repeat);
    // The skipped day still shows the session it skipped.
    expect(days[0].session, days[1].session);
    expect(days[1].session!.kind, RunWalkKind.main);
    expect(days[1].skip, isNull);
    // The rest of the plan follows one run later.
    final reference = sessions(generateRunWalkPlan(start: start, end: start));
    expect(reference.single, days[1].session);
    expect(days[2].session!.kind, RunWalkKind.easy);
  });

  test('a repeated session pushes every later session back by one run', () {
    final base = sessions(plan(days: 9));
    final shifted = sessions(plan(skipped: {start.addDays(2)}, days: 9));

    // Run 3 (index 2, Thursday, main) is skipped and repeats: the skipped
    // day and the next run day show the same session, then the base plan
    // continues from there.
    expect(shifted.sublist(0, 3), base.sublist(0, 3));
    expect(shifted[3], base[2]);
    expect(shifted[4], base[3]);
  });

  test('a skipped run is not counted as done for later skips', () {
    final days = plan(skipped: {start, start.addDays(1)});

    expect(days[0].skip, SkipAdaptation.repeat);
    expect(days[1].skip, SkipAdaptation.repeat);
    // Neither run was done, so day 3 still holds the first main run.
    expect(days[2].session, days[0].session);
    expect(days[2].skip, isNull);
  });

  test('carries on when the next session is not longer than the longest '
      'recent run by more than 10 %', () {
    const run = RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 120);
    const flat = [run, run, run, run];
    // Run 1 done, run 2 (easy) skipped: the next easy run has the same
    // 300 s of running as the longest recent run (300 s).
    final days = plan(
      skipped: {start.addDays(1)},
      main: flat,
      easy: flat,
      days: 8,
    );

    expect(days[1].skip, SkipAdaptation.carryOn);
    expect(days[2].session!.kind, RunWalkKind.main);
    // The progression moved on: run 3 is the second main run, run 4 the
    // second easy run.
    // Friday is a rest day, Saturday has the next run.
    expect(days[3].isRestDay, isTrue);
    expect(days[4].session!.kind, RunWalkKind.easy);
  });

  test('repeats when the next session of the same kind is more than 10 % '
      'above the longest recent run', () {
    // Default tables: run 1 main 360 s, run 2 easy 300 s, both done. Run 3
    // (main 480 s) is skipped. The next main run is 720 s, +100 % over 360 s,
    // so the skipped session repeats. The shorter easy run between them
    // must not decide it.
    final days = plan(skipped: {start.addDays(2)});

    expect(days[2].session!.kind, RunWalkKind.main);
    expect(days[2].session!.interval.repeats, 8);
    expect(days[2].skip, SkipAdaptation.repeat);
    // Friday is a rest day, so the repeat is on Saturday.
    expect(days[3].isRestDay, isTrue);
    expect(days[4].session, days[2].session);
  });

  test('after a skipped easy run the next easy run decides', () {
    // Run 2 (easy 300 s) skipped, next easy is 300 s, within 10 % of the
    // 360 s main run done: carry on.
    final days = plan(skipped: {start.addDays(1)});

    expect(days[1].skip, SkipAdaptation.carryOn);
    expect(days[2].session!.kind, RunWalkKind.main);
  });

  test('repeats when no run was done in the last 30 days', () {
    const long = RunWalkInterval(repeats: 5, runSeconds: 120, walkSeconds: 60);
    const short = RunWalkInterval(repeats: 5, runSeconds: 60, walkSeconds: 60);
    // Run on every day. Day 0 (long) is done, days 1 to 31 are skipped. The
    // skips up to day 30 still see the long run and carry on. Day 31 is
    // 31 days after it: nothing recent is left, so it repeats.
    final days = generateRunWalkPlan(
      start: start,
      end: start.addDays(32),
      runDays: {for (var d = 1; d <= 7; d++) d},
      mainProgression: [long, for (var i = 0; i < 40; i++) short],
      easyProgression: [for (var i = 0; i < 40; i++) short],
      skipped: {for (var i = 1; i <= 31; i++) start.addDays(i)},
    );

    expect(days[30].skip, SkipAdaptation.carryOn);
    expect(days[31].skip, SkipAdaptation.repeat);
  });

  test('a skipped run on a rest day or outside the plan changes nothing', () {
    final withExtra = plan(skipped: {start.addDays(-3), start.addDays(3)});
    // Friday 18.12. is a rest day in the default run days.
    expect(withExtra[3].isRestDay, isTrue);
    expect(withExtra[3].skip, isNull);
    expect(sessions(withExtra), sessions(plan()));
  });

  test('the tables still run out at twelve runs', () {
    expect(
      () => generateRunWalkPlan(
        start: start,
        end: start.addDays(30),
        skipped: {start},
      ),
      throwsStateError,
    );
  });
}
