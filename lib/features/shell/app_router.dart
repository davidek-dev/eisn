import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/design/number_preview.dart';
import '../../l10n/app_localizations.dart';
import '../plan/presentation/today_screen.dart';
import 'placeholder_screen.dart';
import 'section.dart';
import 'shell_scaffold.dart';

part 'app_router.g.dart';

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
  bool showNumberPreview = kDebugMode,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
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
                      _sectionScreen(context, section, showNumberPreview),
                ),
              ],
            ),
        ],
      ),
      // Extension point: EIS-6 adds the debug-only component gallery here,
      // outside the shell, as `if (kDebugMode) GoRoute(path: '/gallery', ...)`.
    ],
  );
}

Widget _sectionScreen(
  BuildContext context,
  Section section,
  bool showNumberPreview,
) {
  if (section == Section.plan) {
    if (!showNumberPreview) return const TodayScreen();
    // Debug builds only; EIS-6 replaces the number preview with the
    // component gallery.
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [TodayScreen(), NumberPreview()],
      ),
    );
  }
  return PlaceholderScreen(
    title: section.label(AppLocalizations.of(context)),
    version: section.availableIn!,
  );
}
