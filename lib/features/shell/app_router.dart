import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/design/components/components.dart';
import '../../core/design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../body/presentation/body_screen.dart';
import '../body/presentation/together_screen.dart';
import '../city/presentation/same_way_screen.dart';
import '../city/presentation/share_run_screen.dart';
import '../exercises/presentation/exercise_detail_screen.dart';
import '../exercises/presentation/exercise_list_screen.dart';
import '../exercises/presentation/exercise_routes.dart';
import '../gallery/presentation/gallery_screen.dart';
import '../goals/presentation/goals_screen.dart';
import '../guided/domain/guided_source.dart';
import '../guided/presentation/guided_routes.dart';
import '../guided/presentation/guided_screen.dart';
import '../home/presentation/home_screen.dart';
import '../plan/domain/exercise_catalog_id.dart';
import '../plan/presentation/calendar_screen.dart';
import '../plan/presentation/plan_setup_screen.dart';
import '../plan/presentation/today_screen.dart';
import '../plan/presentation/week_screen.dart';
import '../run/presentation/live_run_screen.dart';
import '../run/presentation/run_detail_screen.dart';
import '../run/presentation/run_pictures.dart';
import '../run/presentation/run_routes.dart';
import '../run/presentation/run_tab.dart';
import '../settings/presentation/settings_screen.dart';
import '../sleep/presentation/sleep_screen.dart';
import '../strength/presentation/strength_screen.dart';
import 'section.dart';
import 'shell_scaffold.dart';

part 'app_router.g.dart';

/// Paths below the run, strength and body sections.
const ringsPath = 'all';
const hourPath = 'hour';
const wayPath = 'way';
const libraryPath = 'library';
const togetherPath = 'together';

/// Location of the goals, above the shell.
const goalsPath = '/goals';

/// Path of the week view below the plan section.
const weekPath = 'week';

/// Path of one day with its details below the plan section.
const dayPath = 'day';

/// Path of the calendar below the plan section.
const monthPath = 'month';

/// The app router. One branch per [Section], so every tab keeps its own
/// navigation stack and state while another tab is shown.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = buildAppRouter();
  ref.onDispose(router.dispose);
  return router;
}

/// Builds the router. Separate from [appRouter] so tests can start at any
/// location.
GoRouter buildAppRouter({
  String initialLocation = '/plan',
  bool showGallery = kDebugMode,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final rootKey = navigatorKey ?? GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ShellScaffold(navigationShell: navigationShell),
        branches: [
          for (final section in Section.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: section.path,
                  builder: (context, state) =>
                      _sectionScreen(context, section, showGallery),
                  routes: [
                    // The exercise detail opens above the shell, so back
                    // returns to the list or to the today view.
                    if (section == Section.body)
                      GoRoute(
                        path: togetherPath,
                        builder: (context, state) =>
                            TogetherScreen(onBack: context.pop),
                      ),
                    if (section == Section.run) ...[
                      GoRoute(
                        path: ringsPath,
                        builder: (context, state) =>
                            RingsScreen(onBack: context.pop),
                      ),
                      GoRoute(
                        path: hourPath,
                        builder: (context, state) =>
                            BestHourScreen(onBack: context.pop),
                      ),
                      GoRoute(
                        path: wayPath,
                        builder: (context, state) =>
                            WayScreen(onBack: context.pop),
                      ),
                    ],
                    // Before the exercise detail, which matches any path.
                    if (section == Section.strength)
                      GoRoute(
                        path: libraryPath,
                        builder: (context, state) => const ExerciseListScreen(),
                      ),
                    if (section == Section.strength)
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) => ExerciseDetailScreen(
                          id: state.pathParameters['id']!,
                        ),
                      ),
                    if (section == Section.plan) ...[
                      GoRoute(
                        path: weekPath,
                        builder: (context, state) =>
                            WeekScreen(onBack: context.pop),
                      ),
                      GoRoute(
                        path: monthPath,
                        builder: (context, state) =>
                            CalendarScreen(
                              onBack: context.pop,
                              onOpenDay: () => context.push(
                                '${Section.plan.path}/$dayPath',
                              ),
                              onStart: ({required routine}) => context.push(
                                routine
                                    ? guidedPath(GuidedSource.routine)
                                    : runPath,
                              ),
                              onOpenRun: (id) =>
                                  context.push(runDetailPath(id)),
                            ),
                      ),
                      GoRoute(
                        path: dayPath,
                        builder: (context, state) =>
                            TodayScreen(onBack: context.pop),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
      // Every build: the settings, outside the shell.
      GoRoute(
        path: settingsPath,
        builder: (context, _) =>
            SettingsScreen(onOpenPlan: () => context.push(planSetupPath)),
      ),
      // The live run: above the shell, nothing but the run in reach.
      GoRoute(path: runPath, builder: (context, _) => const LiveRunScreen()),
      GoRoute(
        path: goalsPath,
        builder: (context, _) => GoalsScreen(onBack: context.pop),
      ),
      // A stored run, above the shell like the live run.
      GoRoute(
        path: runDetailRoute,
        builder: (context, state) => RunDetailScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? -1,
          onClose: context.pop,
        ),
      ),
      GoRoute(
        path: sameWayRoute,
        builder: (context, state) => SameWayScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? -1,
          onClose: context.pop,
        ),
      ),
      GoRoute(
        path: runShareRoute,
        builder: (context, state) => ShareRunScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? -1,
          onClose: context.pop,
        ),
      ),
      // A guided training: above the shell, like the live run.
      GoRoute(
        path: guidedRoute,
        builder: (context, state) => GuidedScreen(
          source: GuidedSource.fromKey(state.pathParameters['key']!),
        ),
      ),
      GoRoute(
        path: planSetupPath,
        builder: (context, _) => PlanSetupScreen(onDone: context.pop),
      ),
      // Debug builds only: the component gallery, outside the shell.
      if (showGallery)
        GoRoute(path: galleryPath, builder: (_, _) => const GalleryScreen()),
    ],
  );
}

Widget _sectionScreen(BuildContext context, Section section, bool showGallery) {
  if (section == Section.plan) {
    return HomeScreen(
      onOpenCalendar: () => context.push('${Section.plan.path}/$monthPath'),
      onOpenDay: () => context.push('${Section.plan.path}/$dayPath'),
      onOpenSettings: () => context.push(settingsPath),
      onOpenGoals: () => context.push(goalsPath),
      onOpenSleep: () => context.go(Section.sleep.path),
      onOpenBody: () => context.go(Section.body.path),
      onOpenRuns: () => context.go(Section.run.path),
      // Debug builds only: the way into the component gallery.
      footer: showGallery
          ? Padding(
              padding: const EdgeInsets.only(top: Space.l),
              child: EisnSecondaryButton(
                label: AppLocalizations.of(context).galleryOpen,
                onPressed: () => context.push(galleryPath),
              ),
            )
          : null,
    );
  }
  return switch (section) {
    Section.run => RunTab(
      onAllRuns: () => context.push('${Section.run.path}/$ringsPath'),
      onBestHour: () => context.push('${Section.run.path}/$hourPath'),
      onWay: () => context.push('${Section.run.path}/$wayPath'),
    ),
    Section.sleep => SleepScreen(onConnect: () => context.push(settingsPath)),
    Section.body => BodyScreen(
      onTogether: () => context.push('${Section.body.path}/$togetherPath'),
      onConnect: () => context.push(settingsPath),
    ),
    _ => StrengthScreen(
      onRoutine: () => context.push(guidedPath(GuidedSource.routine)),
      onStrength: () => context.push(guidedPath(GuidedSource.strength)),
      onLibrary: () => context.push('${Section.strength.path}/$libraryPath'),
      onExercise: (dose) =>
          context.push(exerciseDetailPath(catalogIdOf(dose))),
    ),
  };
}
