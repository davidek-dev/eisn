import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/design/components/components.dart';
import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../exercises/presentation/exercise_detail_screen.dart';
import '../exercises/presentation/exercise_list_screen.dart';
import '../gallery/presentation/gallery_screen.dart';
import '../guided/domain/guided_target.dart';
import '../guided/presentation/guided_screen.dart';
import '../plan/presentation/plan_setup_screen.dart';
import '../plan/presentation/today_screen.dart';
import '../plan/presentation/week_screen.dart';
import '../settings/presentation/settings_screen.dart';
import 'placeholder_screen.dart';
import 'section.dart';
import 'shell_scaffold.dart';

part 'app_router.g.dart';

/// Path of the week view below the plan section.
const weekPath = 'week';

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
                    if (section == Section.strength)
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) => ExerciseDetailScreen(
                          id: state.pathParameters['id']!,
                        ),
                      ),
                    if (section == Section.plan)
                      GoRoute(
                        path: weekPath,
                        builder: (context, state) =>
                            WeekScreen(onBack: context.pop),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
      // The guided training mode, above the shell so the navigation bar is
      // hidden while training (EIS-21).
      GoRoute(
        path: '/guided/:target',
        redirect: (context, state) =>
            GuidedTarget.fromPath(state.pathParameters['target']!) == null
            ? '/plan'
            : null,
        builder: (context, state) => GuidedScreen(
          target: GuidedTarget.fromPath(state.pathParameters['target']!)!,
          onClose: context.pop,
        ),
      ),
      // Every build: the settings, outside the shell.
      GoRoute(
        path: settingsPath,
        builder: (context, _) =>
            SettingsScreen(onOpenPlan: () => context.push(planSetupPath)),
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
    return TodayScreen(
      headerAction: EisnIconButton(
        icon: EisnIcons.account,
        label: AppLocalizations.of(context).settingsOpen,
        onPressed: () => context.push(settingsPath),
      ),
      onOpenWeek: () => context.push('${Section.plan.path}/$weekPath'),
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
  if (section == Section.strength) return const ExerciseListScreen();
  return PlaceholderScreen(
    title: section.label(AppLocalizations.of(context)),
    version: section.availableIn!,
  );
}
