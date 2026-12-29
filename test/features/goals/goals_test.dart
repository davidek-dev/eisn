import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/goals/domain/goal.dart';
import 'package:eisn/features/goals/domain/goal_facts.dart';
import 'package:eisn/features/goals/presentation/goal_shapes.dart';
import 'package:eisn/features/goals/presentation/goals_screen.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../home_fakes.dart';

void main() {
  RunFacts run(int day, double km, {int minutes = 30}) => RunFacts(
    startedAt: DateTime(2026, 12, day, 9),
    meters: km * 1000,
    moving: Duration(minutes: minutes),
  );

  GoalProgress of(Goal goal, GoalFacts facts) =>
      goalProgress(facts).firstWhere((p) => p.goal == goal);

  test('steps count totals and never go back', () {
    final facts = GoalFacts(runs: [run(1, 5.2), run(3, 2), run(5, 3)]);
    final distance = of(Goal.distance, facts);
    expect(distance.reached, 1);
    expect(distance.next!.amount, 10);
    expect(distance.share, closeTo(0.52, 0.001));
    expect(distance.reachedIds, {'distance.kupfr'});
    expect(of(Goal.runs, facts).amount, 3);
    expect(of(Goal.places, facts).amount, closeTo(10.2, 0.001));
    expect(of(Goal.firstRun, facts).reached, 1);
    expect(of(Goal.comeback, facts).reached, 0);
  });

  test('a half marathon counts at its official length', () {
    const half = GoalProgress(Goal.distance, 21.0975);
    expect(half.reached, 3);
    expect(const GoalProgress(Goal.distance, 21.09).reached, 2);
  });

  test('back after ten days is a comeback', () {
    final facts = GoalFacts(runs: [run(1, 2), run(12, 2)]);
    expect(of(Goal.comeback, facts).reached, 1);
  });

  test('like a clock gets better with a smaller value', () {
    expect(const GoalProgress(Goal.likeAClock, 5).reached, 1);
    expect(const GoalProgress(Goal.likeAClock, 1.5).reached, 3);
    expect(const GoalProgress(Goal.likeAClock, null).reached, 0);
    expect(const GoalProgress(Goal.likeAClock, 12).share, 0.5);
  });

  test('stopping because of pain counts once, not again', () {
    expect(of(Goal.goodCall, const GoalFacts(stoppedForPain: true)).next, null);
    expect(Goal.goodCall.isLadder, isFalse);
  });

  test('weeks count training days, rested runs need a good night', () {
    final facts = GoalFacts(
      runs: [run(15, 2), run(17, 2)],
      trainingDays: {
        PlanDate(2026, 12, 15),
        PlanDate(2026, 12, 17),
        PlanDate(2026, 12, 22),
      },
      restedDays: {PlanDate(2026, 12, 17), PlanDate(2026, 12, 18)},
    );
    expect(of(Goal.weeks, facts).amount, 2);
    expect(of(Goal.wellRested, facts).amount, 1);
  });

  group('facts from a route', () {
    // Invented places, a straight line north with 2.5 m per second.
    List<PositionFix> route(DateTime start, {double from = 10}) => [
      for (var i = 0; i <= 900; i++)
        PositionFix(
          latitude: from + i * 0.0000225,
          longitude: 20,
          time: start.add(Duration(seconds: i)),
        ),
    ];
    RunFacts facts(DateTime start, {double from = 10, IntervalPlan? plan}) =>
        RunFacts.from(
          startedAt: start,
          meters: 2252,
          moving: const Duration(minutes: 15),
          plan: plan ?? IntervalPlan.none,
          route: route(start, from: from),
        );

    test('the same way is recognised, another one is not', () {
      final a = facts(DateTime.utc(2026, 6, 1, 12));
      expect(a.sameWay(facts(DateTime.utc(2026, 6, 3, 12))), isTrue);
      expect(a.sameWay(facts(DateTime.utc(2026, 6, 3, 12), from: 11)), isFalse);
    });

    test('knows running without a break and equal intervals', () {
      final free = facts(DateTime.utc(2026, 6, 1, 12));
      expect(free.nonStop, const Duration(minutes: 15));
      expect(free.fasterAtTheEnd, isFalse);
      final plan = IntervalPlan([
        for (var i = 0; i < 5; i++) ...const [
          IntervalSegment(RunPhase.run, Duration(seconds: 120)),
          IntervalSegment(RunPhase.walk, Duration(seconds: 60)),
        ],
      ]);
      final parts = facts(DateTime.utc(2026, 6, 1, 12), plan: plan);
      expect(parts.nonStop, const Duration(minutes: 2));
      expect(parts.intervalSpread, lessThan(6));
    });

    test('knows night and early morning from the sun', () {
      // Longitude 20 is about 80 minutes ahead of UTC.
      expect(facts(DateTime.utc(2026, 6, 1, 21)).dark, isTrue);
      expect(facts(DateTime.utc(2026, 6, 1, 11)).dark, isFalse);
    });
  });

  test('the sun is where an almanac says', () {
    // Greenwich at noon on the June solstice: 90 - 51.48 + 23.44 degrees.
    expect(
      sunHeight(51.48, 0, DateTime.utc(2026, 6, 21, 12, 2)),
      closeTo(61.96, 0.3),
    );
    expect(sunHeight(51.48, 0, DateTime.utc(2026, 12, 21, 0)), lessThan(-55));
  });

  test('every picture has only real numbers, in every metal and moment', () {
    for (final goal in Goal.values) {
      for (final step in goal.steps) {
        for (var t = 0.0; t <= unlockLength; t += 5) {
          final dots = unlockDots(
            goal,
            step.metal,
            t,
            colors: List.filled(4, const Color(0xFFFFFFFF)),
            center: 0,
            middle: 0,
            size: 100,
          );
          expect(dots, isNotEmpty);
          for (final d in dots) {
            expect(
              d.x.isFinite && d.y.isFinite && d.r.isFinite && d.r > 0,
              isTrue,
              reason: '${goal.name} ${step.metal.name} at $t',
            );
          }
        }
      }
    }
  });

  testWidgets('shows all goals and opens a ladder', (tester) async {
    for (final scale in [1.0, 2.0]) {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(scale),
          overrides: homeOverrides(
            goals: goalProgress(GoalFacts(runs: [run(1, 4.1), run(3, 2)])),
          ),
          child: MaterialApp(
            theme: EisnTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: GoalsScreen(onBack: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('next: 5 km'), findsOneWidget);
      expect(find.text('4.1 of 5'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('distance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('gold.').last);
      await tester.pumpAndSettle();
      expect(find.text('marathon'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
