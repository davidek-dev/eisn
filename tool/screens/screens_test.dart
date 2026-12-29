// Renders the main screens with sample data to PNG files, to compare them
// with the design. Not part of the test suite; run it with
// `flutter test tool/screens/screens_test.dart`. The files go to
// build/screens/.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/city/data/city_providers.dart';
import 'package:eisn/features/goals/domain/goal.dart';
import 'package:eisn/features/goals/presentation/goal_view.dart';
import 'package:eisn/features/guided/domain/guided_source.dart';
import 'package:eisn/features/guided/presentation/guided_routes.dart';
import 'package:eisn/features/health/domain/health_history.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/run/domain/run_draft.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:eisn/features/run/presentation/how_was_it.dart';
import 'package:eisn/features/run/presentation/live_run_active.dart';
import 'package:eisn/features/run/presentation/live_run_view_model.dart';
import 'package:eisn/features/run/presentation/run_detail_screen.dart';
import 'package:eisn/features/run/presentation/run_routes.dart';
import 'package:eisn/features/run/presentation/where_it_hurts.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/settings/presentation/settings_screen.dart';
import 'package:eisn/features/shell/app_router.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/features/city/city_sample.dart';
import '../../test/features/exercises/test_catalog.dart';
import '../../test/features/home_fakes.dart';
import '../../test/features/plan/fake_training_session_repository.dart';
import '../../test/features/plan/test_plan_settings.dart';
import '../../test/features/settings/fake_settings_repository.dart';

final now = DateTime(2026, 12, 17, 18, 24);
const _plan =
    'w300,r60,w120,r60,w120,r60,w120,r60,w120,r60,w120,r60,w120,r60,w120,'
    'r60,w420';

// Invented runs, in the middle of the sea.
final runs = [
  for (var i = 0; i < 16; i++)
    RunSummary(
      id: 16 - i,
      startedAt: DateTime(2026, 12, 16 - i * 2, i.isEven ? 18 : 8, 12),
      finishedAt: DateTime(2026, 12, 16 - i * 2, i.isEven ? 18 : 8, 46),
      movingTime: const Duration(minutes: 34),
      distanceMeters: 3640 - i * 105 - (i % 3) * 120,
      hasRoute: true,
      plan: decodeIntervals(_plan),
    ),
];

List<PositionFix> route(RunSummary run) {
  final plan = run.intervals;
  final fixes = <PositionFix>[];
  var way = 0.0;
  for (var s = 0; s <= 2040; s += 3) {
    final phase = plan.positionAt(Duration(seconds: s))?.phase.name;
    way += phase == 'run' ? 0.0088 : 0.0052;
    final wave = 1 + 0.18 * math.sin(way * 3 + 1) + 0.08 * math.sin(way * 7);
    fixes.add(
      PositionFix(
        latitude: 1 + math.sin(way * 1.35) * 0.0042 * wave,
        longitude: 1 + math.cos(way * 1.35) * 0.0036 * wave,
        time: run.startedAt.add(Duration(seconds: s)),
      ),
    );
  }
  return fixes;
}

final health = [
  for (var i = 0; i < 80; i++) ...[
    HealthSample(
      HealthSampleKind.weight,
      now.subtract(Duration(days: i, hours: 11)),
      80 + i * 0.045 + math.sin(i * 1.7) * 0.3,
    ),
    HealthSample(
      HealthSampleKind.bodyFat,
      now.subtract(Duration(days: i, hours: 11)),
      21.4 + i * 0.025,
    ),
    HealthSample(
      HealthSampleKind.sleep,
      now.subtract(Duration(days: i, hours: 11)),
      6.9 + math.sin(i * 2.1) * 1.1,
    ),
    HealthSample(
      HealthSampleKind.rested,
      now.subtract(Duration(days: i, hours: 12)),
      (3 + math.sin(i * 2.1) * 1.6 + math.sin(i * 0.7) * 0.4)
          .round()
          .clamp(1, 5)
          .toDouble(),
    ),
  ],
];

/// Runs through the sample city, each a little faster than the one before.
const cityRun = 99;
final cityRuns = [
  for (var i = 0; i < 7; i++)
    RunSummary(
      id: cityRun - i,
      startedAt: DateTime(2026, 12, 16 - i * 3, 18, 12),
      finishedAt: DateTime(2026, 12, 16 - i * 3, 18, 48),
      movingTime: Duration(seconds: 2040 + i * 45 - (i.isEven ? 0 : 70)),
      distanceMeters: 3640,
      hasRoute: true,
      plan: decodeIntervals(_plan),
    ),
];

class _Runs implements RunRepository {
  @override
  Future<RunSummary?> run(int id) async =>
      [...runs, ...cityRuns].firstWhere((r) => r.id == id);

  @override
  Future<List<PositionFix>> route(int id) async {
    if (id < 90) return _route(runs.firstWhere((r) => r.id == id));
    final run = cityRuns.firstWhere((r) => r.id == id);
    final way = sampleRoute();
    return [
      for (final (i, p) in way.indexed)
        PositionFix(
          latitude: p.lat,
          longitude: p.lon,
          time: run.startedAt.add(run.movingTime * (i / way.length)),
        ),
    ];
  }

  List<PositionFix> _route(RunSummary run) => routeOf(run);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<PositionFix> routeOf(RunSummary run) => route(run);

const goals = [
  GoalProgress(Goal.distance, 4.02),
  GoalProgress(Goal.runs, 16),
  GoalProgress(Goal.weeks, 5),
  GoalProgress(Goal.nonStop, 6),
  GoalProgress(Goal.places, 41),
  GoalProgress(Goal.newWays, 4),
  GoalProgress(Goal.sameLoop, 9),
  GoalProgress(Goal.afterDark, 2),
  GoalProgress(Goal.beforeSunrise, 0),
  GoalProgress(Goal.routine, 7),
  GoalProgress(Goal.hours, 8.9),
  GoalProgress(Goal.likeAClock, 10),
  GoalProgress(Goal.wellRested, 6),
  GoalProgress(Goal.firstRun, 1),
  GoalProgress(Goal.goodCall, 1),
  GoalProgress(Goal.fullWeek, 1),
  GoalProgress(Goal.comeback, 0),
  GoalProgress(Goal.newYear, 0),
  GoalProgress(Goal.fasterAtTheEnd, 0),
];

void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT']!;
    final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
    final roboto = FontLoader('Roboto');
    for (final f in fonts.listSync().whereType<File>()) {
      if (RegExp(r'Roboto-\w+\.ttf$').hasMatch(f.path)) {
        roboto.addFont(
          f.readAsBytes().then((b) => ByteData.sublistView(b)),
        );
      }
    }
    await roboto.load();
    final dots = FontLoader('Doto')
      ..addFont(
        File('assets/fonts/doto/Doto-Variable.ttf').readAsBytes().then(
          (b) => ByteData.sublistView(b),
        ),
      );
    await dots.load();
    Directory('build/screens').createSync(recursive: true);
  });

  final boundary = GlobalKey();

  Future<void> shoot(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      final object =
          boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await object.toImage(pixelRatio: 1.25);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        'build/screens/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> show(
    WidgetTester tester,
    String name, {
    String? path,
    Widget? home,
    double height = 844,
    AccentPalette palette = Palettes.coral,
    Future<void> Function()? then,
  }) async {
    tester.view
      ..physicalSize = Size(390, height)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: 24, bottom: 20);
    addTearDown(tester.view.reset);
    final overrides = [
      testCatalogOverride,
      ...homeOverrides(
        runs: name.startsWith('44') ? cityRuns : runs,
        health: health,
        feels: {for (final r in runs) r.id: 5 + (r.id * 7) % 5},
        height: 180,
        goals: goals,
      ),
      runRepositoryProvider.overrideWithValue(_Runs()),
      planSettingsProvider.overrideWithValue(testPlanSettings),
      nowProvider.overrideWithValue(now),
      trainingSessionRepositoryProvider.overrideWithValue(
        FakeTrainingSessionRepository(
          sessions: [
            for (final (i, r) in runs.take(3).indexed)
              TrainingSession(
                id: i + 1,
                scheduledAt: DateTime(
                  r.startedAt.year,
                  r.startedAt.month,
                  r.startedAt.day,
                ),
                kind: SessionKind.run,
                title: 'main run',
                plannedMinutes: 39,
                completedAt: r.finishedAt,
              ),
          ],
        ),
      ),
      trainingLogRepositoryProvider.overrideWithValue(
        FakeTrainingLogRepository(),
      ),
      morningRoutineRepositoryProvider.overrideWithValue(
        FakeMorningRoutineRepository(),
      ),
      settingsRepositoryProvider.overrideWithValue(
        FakeSettingsRepository(palette)..mapOnline = name != '40-share-ask',
      ),
    ];
    overrides.addAll([
      mapTilesProvider.overrideWithValue(SampleTiles()),
      openCityStudioProvider.overrideWithValue(
        (route, tiles) async => SampleStudio(route, tiles),
      ),
    ]);
    final theme = EisnTheme.dark(palette);
    Widget wrap(BuildContext context, Widget? child) => RepaintBoundary(
      key: boundary,
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Roboto'),
        child: child!,
      ),
    );
    final themed = theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
    );
    final app = path == null
        ? MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themed,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: wrap,
            home: home,
          )
        : MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: themed,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: wrap,
            routerConfig: buildAppRouter(
              initialLocation: path,
              showGallery: false,
            ),
          );
    await tester.pumpWidget(
      ProviderScope(key: UniqueKey(), overrides: overrides, child: app),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (then != null) {
      await then();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await shoot(tester, name);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  LiveRunState live(int second, {bool paused = false}) {
    final start = now.subtract(Duration(seconds: second));
    final source = runs.first;
    var session = RunSession.idle(plan: source.intervals).start(start);
    for (final fix in route(source)) {
      final offset = fix.time.difference(source.startedAt);
      if (offset.inSeconds > second) break;
      final at = start.add(offset);
      session = session.addFix(
        PositionFix(
          latitude: fix.latitude,
          longitude: fix.longitude,
          time: at,
          accuracyMeters: 3,
        ),
        at,
      );
    }
    return LiveRunState(
      stage: LiveRunStage.active,
      session: paused ? session.pause(now) : session,
      now: now,
      plannedRun: true,
    );
  }

  Widget active(LiveRunState state) => LiveRunActive(
    state: state,
    onPause: () {},
    onResume: () {},
    onFinish: () {},
  );

  testWidgets('share', (tester) async {
    Future<void> drawn() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump(const Duration(milliseconds: 700));
      }
    }

    await show(tester, '44-same-way', path: sameWayPath(cityRun), height: 980);
    await show(tester, '44-run-with-map', path: runDetailPath(cityRun));

    final path = runSharePath(cityRun);
    await show(tester, '40-share-ask', path: path);
    await show(tester, '41-share-ring', path: path, then: drawn);
    await show(
      tester,
      '42-share-near-night',
      path: path,
      then: () async {
        await drawn();
        await tester.tap(find.text('close'));
        await tester.tap(find.bySemanticsLabel('night'));
        await drawn();
      },
    );
    await show(
      tester,
      '43-share-colour',
      path: path,
      palette: Palettes.all[2],
      then: () async {
        await drawn();
        await tester.tap(find.bySemanticsLabel('your colour'));
        await drawn();
      },
    );
  });

  testWidgets('screens', (tester) async {
    await show(tester, '01-home', path: '/plan');
    await show(tester, '02-home-long', path: '/plan', height: 1500);
    await show(
      tester,
      '03-home-runs',
      path: '/plan',
      then: () => tester.tap(find.bySemanticsLabel('your runs')),
    );
    await show(
      tester,
      '04-home-weeks',
      path: '/plan',
      then: () => tester.tap(find.bySemanticsLabel('twelve weeks')),
    );
    await show(tester, '05-calendar', path: '/plan/month');
    await show(
      tester,
      '06-list',
      path: '/plan/month',
      then: () => tester.tap(find.bySemanticsLabel('show as a list')),
    );
    await show(tester, '07-day', path: '/plan/day');
    await show(tester, '08-ready', path: runPath);
    await show(tester, '09-run', home: active(live(860)));
    await show(tester, '10-walk', home: active(live(950)));
    await show(tester, '11-paused', home: active(live(860, paused: true)));
    await show(
      tester,
      '12-big',
      home: active(live(860)),
      then: () => tester.tapAt(const Offset(195, 380)),
    );
    await show(
      tester,
      '13-summary',
      home: RunDetailScreen(id: 16, onClose: () {}, onHowWasIt: () {}),
    );
    await show(
      tester,
      '14-feel',
      home: HowWasIt(onSave: (_, _, _) async {}, onSkip: () {}),
    );
    await show(
      tester,
      '15-where',
      home: WhereItHurts(
        initialStrength: 3,
        onSave: (_) async {},
        onBack: () {},
      ),
    );
    await show(tester, '16-run-tab', path: '/run', height: 1000);
    await show(tester, '17-rings', path: '/run/all');
    await show(tester, '18-hour', path: '/run/hour');
    await show(tester, '19-way', path: '/run/way');
    await show(tester, '20-strength', path: '/strength');
    await show(tester, '21-sleep', path: '/sleep');
    await show(tester, '22-body', path: '/body');
    await show(tester, '23-together', path: '/body/together');
    await show(tester, '24-goals', path: '/goals', height: 1250);
    await show(
      tester,
      '25-goal-gold',
      home: GoalMoment(
        goal: Goal.runs,
        step: Goal.runs.steps[3],
        buttonLabel: 'done',
        onDone: () {},
      ),
      then: () => tester.pump(const Duration(milliseconds: 3000)),
    );
    await show(
      tester,
      '26-goal-eisn',
      home: GoalMoment(
        goal: Goal.runs,
        step: Goal.runs.steps[4],
        buttonLabel: 'done',
        onDone: () {},
      ),
      then: () => tester.pump(const Duration(seconds: 7)),
    );
    await show(tester, '27-routine', path: guidedPath(GuidedSource.routine));
    await show(
      tester,
      '31-routine-on',
      path: guidedPath(GuidedSource.routine),
      then: () async {
        await tester.tap(find.text('start'));
        await tester.pump(const Duration(seconds: 2));
      },
    );
    await show(tester, '28-settings', path: settingsPath);
    await show(tester, '29-home-sea', path: '/plan', palette: Palettes.sea);
    await show(
      tester,
      '30-run-olympic',
      home: active(live(860)),
      palette: Palettes.olympic,
    );
  });
}
