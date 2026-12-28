import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/exercises/presentation/exercise_detail_screen.dart';
import 'package:eisn/features/exercises/presentation/exercise_list_screen.dart';
import 'package:eisn/features/gallery/presentation/gallery_screen.dart';
import 'package:eisn/features/guided/presentation/guided_screen.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/plan_setup_repository.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/presentation/plan_setup_screen.dart';
import 'package:eisn/features/plan/presentation/week_screen.dart';
import 'package:eisn/features/run/data/run_providers.dart';
import 'package:eisn/features/run/presentation/live_run_screen.dart';
import 'package:eisn/features/run/presentation/run_routes.dart';
import 'package:eisn/features/run/presentation/run_screen.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/settings/presentation/settings_screen.dart';
import 'package:eisn/features/shell/app_router.dart';
import 'package:eisn/features/shell/placeholder_screen.dart';
import 'package:eisn/features/shell/section.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../exercises/test_catalog.dart';
import '../plan/fake_plan_setup_repository.dart';
import '../plan/fake_training_session_repository.dart';
import '../plan/test_plan_settings.dart';
import '../settings/fake_settings_repository.dart';

late GoRouter _router;

Future<void> _pump(
  WidgetTester tester, {
  String location = '/plan',
  bool showGallery = false,
  DateTime? now,
}) async {
  // The gallery has looping loaders; a still frame lets pumpAndSettle end.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  // Tall enough for the week strip and the day below it.
  tester.view
    ..physicalSize = const Size(2400, 4800)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  _router = buildAppRouter(initialLocation: location, showGallery: showGallery);
  addTearDown(_router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        testCatalogOverride,
        runHistoryProvider.overrideWith((ref) async => const []),
        if (now != null) ...[
          planSettingsProvider.overrideWithValue(testPlanSettings),
          nowProvider.overrideWithValue(now),
        ],
        trainingSessionRepositoryProvider.overrideWithValue(
          FakeTrainingSessionRepository(),
        ),
        trainingLogRepositoryProvider.overrideWithValue(
          FakeTrainingLogRepository(),
        ),
        morningRoutineRepositoryProvider.overrideWithValue(
          FakeMorningRoutineRepository(),
        ),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
        planSetupRepositoryProvider.overrideWithValue(
          FakePlanSetupRepository(),
        ),
      ],
      child: MaterialApp.router(
        theme: EisnTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: _router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String get _location => _router.state.uri.path;

Finder _icon(EisnIconData icon) =>
    find.byWidgetPredicate((w) => w is EisnIcon && w.icon == icon);

void main() {
  testWidgets('opens on the plan section by default', (tester) async {
    await _pump(tester);

    expect(_location, '/plan');
    expect(find.text('today'), findsOneWidget);
  });

  group('settings', () {
    testWidgets('are reachable in a release build, without the gallery', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);
      expect(find.text('component gallery'), findsNothing);

      // The avatar on the plan tab, spoken as "settings".
      expect(find.bySemanticsLabel('settings'), findsOneWidget);
      expect(
        tester.getSize(find.bySemanticsLabel('settings')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(_icon(EisnIcons.account));
      await tester.pumpAndSettle();

      expect(_location, settingsPath);
      expect(find.byType(SettingsScreen), findsOneWidget);
      // Outside the shell: no navigation bar.
      expect(find.byType(EisnNavigationBar), findsNothing);
      semantics.dispose();
    });

    testWidgets('lead to the plan setup and back', (tester) async {
      await _pump(tester, location: settingsPath);

      await tester.tap(find.text('choose the days you run'));
      await tester.pumpAndSettle();

      expect(_location, planSetupPath);
      expect(find.byType(PlanSetupScreen), findsOneWidget);

      await tester.scrollUntilVisible(find.text('start plan'), 200);
      await tester.tap(find.text('start plan'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(EisnDialog),
          matching: find.text('start plan'),
        ),
      );
      await tester.pumpAndSettle();

      // Back on the settings screen, which opened the setup.
      expect(_location, settingsPath);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('open from a deep link and go back to plan', (tester) async {
      await _pump(tester, location: settingsPath);
      expect(find.byType(SettingsScreen), findsOneWidget);

      _router.go('/plan');
      await tester.pumpAndSettle();

      expect(find.text('today'), findsOneWidget);
    });
  });

  testWidgets('every nav item goes to its route', (tester) async {
    await _pump(tester);

    for (final section in Section.values) {
      await tester.tap(_icon(section.icon));
      await tester.pumpAndSettle();

      expect(_location, section.path);
    }
  });

  testWidgets('later sections show a lowercase empty state', (tester) async {
    await _pump(tester);

    for (final (section, title, version) in [
      (Section.sleep, 'sleep', 'v0.2'),
      (Section.body, 'body', 'v0.4'),
    ]) {
      // A rest day shows the sleep icon in the content too.
      await tester.tap(
        find.descendant(
          of: find.byType(EisnNavigationBar),
          matching: _icon(section.icon),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(PlaceholderScreen),
          matching: find.text(title),
        ),
        findsOneWidget,
      );
      expect(find.text('coming in $version'), findsOneWidget);
    }
  });

  group('live run', () {
    test('has a path no section uses', () {
      expect(Section.values.map((s) => s.path), isNot(contains(runPath)));
    });

    testWidgets('opens from the run card on the today view', (tester) async {
      // A Thursday: a run day.
      await _pump(tester, now: DateTime(2026, 12, 17, 9));

      final start = find.text('start run');
      await tester.scrollUntilVisible(
        start,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Clear the bottom navigation bar, which floats over the list.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(start);
      await tester.pumpAndSettle();

      expect(find.byType(LiveRunScreen), findsOneWidget);
      expect(find.byType(EisnNavigationBar), findsNothing);
    });

    testWidgets('opens from the run section, also on a rest day', (
      tester,
    ) async {
      // A Friday: no planned run, so it is a free run.
      await _pump(tester, location: '/run', now: DateTime(2026, 12, 18, 9));
      expect(find.byType(RunScreen), findsOneWidget);
      expect(find.text('free run, no intervals'), findsOneWidget);

      await tester.tap(find.text('start run'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveRunScreen), findsOneWidget);
    });
  });

  testWidgets('a deep link opens the section and highlights its tab', (
    tester,
  ) async {
    await _pump(tester, location: '/sleep');

    expect(_location, '/sleep');
    expect(find.text('coming in v0.2'), findsOneWidget);
    expect(find.text('today'), findsNothing);
  });

  testWidgets('keeps the state of a section while another is shown', (
    tester,
  ) async {
    await _pump(tester);
    // The plan branch stays mounted: its element survives a round trip.
    final before = tester.element(find.text('today'));
    await tester.tap(_icon(EisnIcons.run));
    await tester.pumpAndSettle();
    await tester.tap(_icon(EisnIcons.plan));
    await tester.pumpAndSettle();

    final after = tester.element(find.text('today'));
    expect(identical(before, after), isTrue);
  });

  testWidgets('back from another section returns to plan', (tester) async {
    await _pump(tester, location: '/strength');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(_location, '/plan');
    expect(find.text('today'), findsOneWidget);
  });

  testWidgets('back on plan is left to the system', (tester) async {
    await _pump(tester);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isFalse);
    expect(_location, '/plan');
  });

  testWidgets('the plan screen has no gallery button in release', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('component gallery'), findsNothing);
  });

  testWidgets('the gallery button opens the gallery in debug', (tester) async {
    await _pump(tester, showGallery: true);

    // The button follows the content, which may run past the screen.
    await tester.scrollUntilVisible(
      find.text('component gallery'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('component gallery'));
    await tester.pumpAndSettle();

    expect(_location, galleryPath);
    expect(find.byType(GalleryScreen), findsOneWidget);
  });

  testWidgets('the gallery route exists only in debug', (tester) async {
    await _pump(tester, location: galleryPath, showGallery: true);
    expect(find.byType(GalleryScreen), findsOneWidget);
  });

  testWidgets('the gallery route is absent in release', (tester) async {
    await _pump(tester, location: galleryPath);
    expect(find.byType(GalleryScreen), findsNothing);
  });

  group('exercise library', () {
    testWidgets('the strength tab shows the list, a row opens the detail', (
      tester,
    ) async {
      await _pump(tester, location: '/strength');
      expect(find.byType(ExerciseListScreen), findsOneWidget);

      await tester.tap(find.text('Plank'));
      await tester.pumpAndSettle();
      expect(_location, '/strength/plank');
      expect(find.byType(ExerciseDetailScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_location, '/strength');
      expect(find.byType(ExerciseListScreen), findsOneWidget);
    });

    testWidgets('a deep link opens the detail, an unknown id the empty state', (
      tester,
    ) async {
      await _pump(tester, location: '/strength/dead_bug');
      expect(find.text('2 x 6 per side'), findsOneWidget);
    });

    testWidgets('an unknown id in a deep link shows the empty state', (
      tester,
    ) async {
      await _pump(tester, location: '/strength/nope');
      expect(find.text('exercise not found'), findsOneWidget);
    });

    testWidgets('a follow-up line in the run card opens its exercise', (
      tester,
    ) async {
      // A Thursday: a run day with stretching after the run.
      await _pump(tester, now: DateTime(2026, 12, 17, 9));

      final line = find.text('calf stretch at the wall: 2 x 30 s');
      await tester.scrollUntilVisible(
        line,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Clear the bottom navigation bar, which floats over the list.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(_location, '/strength/calf_stretch_wall');
      expect(find.byType(ExerciseDetailScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_location, '/plan');
    });

    testWidgets('a routine row links to its exercise and back returns', (
      tester,
    ) async {
      // A Friday: a rest day with the morning routine.
      await _pump(tester, now: DateTime(2026, 12, 18, 9));
      expect(_location, '/plan');

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is EisnIconButton && w.label == 'show cat-cow',
        ),
      );
      await tester.pumpAndSettle();
      expect(_location, '/strength/cat_cow');
      expect(find.byType(ExerciseDetailScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_location, '/plan');
      expect(find.text('today'), findsOneWidget);
    });
  });

  testWidgets('the today view opens the week view inside the shell', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('this week'));
    await tester.pumpAndSettle();

    expect(_location, '/plan/week');
    expect(find.byType(WeekScreen), findsOneWidget);
    // The navigation bar stays.
    expect(_icon(Section.run.icon), findsOneWidget);

    await tester.tap(find.text('back to today'));
    await tester.pumpAndSettle();

    expect(_location, '/plan');
    expect(find.byType(WeekScreen), findsNothing);
  });

  testWidgets('a day picked in the month view shows on the plan tab', (
    tester,
  ) async {
    await _pump(tester, now: DateTime(2026, 12, 17, 9));

    await tester.tap(find.text('month'));
    await tester.pumpAndSettle();
    expect(_location, '/plan/month');
    expect(find.text('december 2026'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('^saturday, december 26')));
    await tester.pumpAndSettle();

    expect(_location, '/plan');
    expect(find.text('saturday'), findsOneWidget);
    expect(find.text('saturday, december 26'), findsOneWidget);
  });

  testWidgets('the routine starts as a guided training above the shell', (
    tester,
  ) async {
    await _pump(tester, now: DateTime(2026, 12, 18, 9));

    await tester.tap(find.text('start routine'));
    await tester.pumpAndSettle();

    expect(_location, '/guided/routine');
    expect(find.byType(GuidedScreen), findsOneWidget);
    expect(find.byType(EisnNavigationBar), findsNothing);
  });
}
