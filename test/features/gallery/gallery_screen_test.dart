import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/gallery/presentation/gallery_screen.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget home) => MaterialApp(
  theme: EisnTheme.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 30000);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('shows every component and the number styles', (tester) async {
    _tall(tester);
    await tester.pumpWidget(_app(const GalleryScreen()));

    expect(find.byType(EisnGlassAppBar), findsOneWidget);
    expect(find.byType(EisnCard), findsWidgets);
    expect(find.byType(EisnMetricTile), findsWidgets);
    expect(find.byType(EisnButton), findsWidgets);
    expect(find.byType(EisnChip), findsWidgets);
    expect(find.byType(EisnSessionRow), findsWidgets);
    expect(find.text('0123456789'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('chips and rows react and the sheet opens', (tester) async {
    _tall(tester);
    await tester.pumpWidget(_app(const GalleryScreen()));

    await tester.tap(find.widgetWithText(EisnChip, 'tempo'));
    await tester.pump();
    expect(
      tester.widget<EisnChip>(find.widgetWithText(EisnChip, 'tempo')).selected,
      isTrue,
    );

    await tester.tap(find.text('easy run'));
    await tester.pump();
    expect(
      tester
          .widget<EisnSessionRow>(
            find.widgetWithText(EisnSessionRow, 'easy run'),
          )
          .checked,
      isTrue,
    );

    await tester.tap(find.text('open sheet'));
    await tester.pumpAndSettle();
    expect(find.text('log a session'), findsOneWidget);
    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    expect(find.text('log a session'), findsNothing);
  });
}
