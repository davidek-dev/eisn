import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/startup_mark.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _mark({required bool loading}) => MaterialApp(
  theme: EisnTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: StartupMark(loading: loading),
);

StartupMarkPainter _painter(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(StartupMark),
      matching: find.byType(CustomPaint),
    ),
  );
  return paint.painter! as StartupMarkPainter;
}

void main() {
  testWidgets('the loader settles back to the solid dot and stops', (
    tester,
  ) async {
    await tester.pumpWidget(_mark(loading: true));
    await tester.pump(Motion.startup);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(Motion.startupLoaderPeriod ~/ 2);
    final painter = _painter(tester);
    final loader = painter.loader as AnimationController;
    expect(painter.loaderMix.value, 1);
    expect(loader.isAnimating, isTrue);

    await tester.pumpWidget(_mark(loading: false));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(Motion.base * 2);
    expect(painter.loaderMix.value, 0);
    expect(loader.isAnimating, isFalse);
  });
}
