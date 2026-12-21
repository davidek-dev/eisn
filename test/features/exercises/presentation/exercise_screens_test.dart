import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/features/exercises/data/exercise_catalog_provider.dart';
import 'package:eisn/features/exercises/presentation/exercise_detail_screen.dart';
import 'package:eisn/features/exercises/presentation/exercise_list_screen.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test_catalog.dart';

Widget _app(Widget home, {List<Override>? overrides}) => ProviderScope(
  retry: (_, _) => null,
  overrides: overrides ?? [testCatalogOverride],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

void main() {
  group('list', () {
    testWidgets('shows exercises with target and dose, filters by category', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const Scaffold(body: ExerciseListScreen())));
      await tester.pumpAndSettle();

      expect(find.text('strength'), findsWidgets);
      expect(find.byType(EisnListTile), findsNWidgets(testCatalog.all.length));
      expect(find.text('Plank'), findsOneWidget);
      expect(find.textContaining('2 x 20 s'), findsWidgets);

      await tester.tap(find.text('mobility'));
      await tester.pumpAndSettle();

      final mobility = testCatalog.all
          .where((e) => e.category.name == 'mobility')
          .length;
      expect(find.byType(EisnListTile), findsNWidgets(mobility));
      expect(find.text('Plank'), findsNothing);

      // The selected chip again, or "all", shows everything.
      await tester.tap(find.text('all'));
      await tester.pumpAndSettle();
      expect(find.byType(EisnListTile), findsNWidgets(testCatalog.all.length));
    });

    testWidgets('shows a skeleton while loading and a message on error', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(body: ExerciseListScreen()),
          overrides: [
            exerciseCatalogProvider.overrideWith(
              (ref) => Future.error(StateError('boom')),
            ),
          ],
        ),
      );
      expect(find.byType(EisnSkeleton), findsWidgets);
      await tester.pumpAndSettle();
      expect(
        find.text('The exercise library could not be loaded.'),
        findsOneWidget,
      );
    });
  });

  group('detail', () {
    Future<void> pump(WidgetTester tester, String id) async {
      await tester.pumpWidget(_app(ExerciseDetailScreen(id: id)));
      await tester.pumpAndSettle();
    }

    testWidgets('shows target, dose and every cue', (tester) async {
      await pump(tester, 'plank');
      final plank = testCatalog.byId('plank')!;

      expect(find.text(plank.name), findsOneWidget);
      expect(find.text(plank.target), findsOneWidget);
      expect(find.text('2 x 20 s'), findsOneWidget);
      for (final cue in plank.cues) {
        expect(find.text(cue), findsOneWidget);
      }
      expect(find.byType(EisnBanner), findsNothing);
      expect(find.textContaining('3 or more'), findsOneWidget);
      expect(find.textContaining('carry on'), findsOneWidget);
      expect(find.textContaining('advanced dose'), findsNothing);
    });

    testWidgets('pogo jumps list contraindications and the dose note', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, 'pogo_jumps');
      final pogo = testCatalog.byId('pogo_jumps')!;

      expect(find.byType(EisnBanner), findsOneWidget);
      for (final item in pogo.contraindications) {
        expect(find.textContaining(item), findsOneWidget);
      }
      expect(find.textContaining('3 or more'), findsOneWidget);
      expect(find.text('3 x 20'), findsOneWidget);
      expect(find.textContaining('advanced dose'), findsOneWidget);
    });

    testWidgets('a per-side dose reads per side', (tester) async {
      await pump(tester, 'dead_bug');
      expect(find.text('2 x 6 per side'), findsOneWidget);
    });

    testWidgets('an unknown id shows an empty state', (tester) async {
      await pump(tester, 'nope');

      expect(find.byType(EisnEmptyState), findsOneWidget);
      expect(find.text('exercise not found'), findsOneWidget);
    });
  });
}
