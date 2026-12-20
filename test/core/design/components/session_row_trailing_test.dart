import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/glyphs.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a trailing button stays reachable beside one checkable row', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var checked = false;
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: EisnSessionRow(
            title: 'cat-cow',
            subtitle: '1 x 10',
            onChanged: (v) => checked = v,
            trailing: EisnIconButton(
              icon: EisnGlyphs.info,
              label: 'show cat-cow',
              onPressed: () => opened++,
            ),
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('cat-cow, 1 x 10'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('cat-cow, 1 x 10')),
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    expect(find.bySemanticsLabel('show cat-cow'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('show cat-cow'));
    expect(opened, 1);
    expect(checked, isFalse);

    await tester.tap(find.text('cat-cow'));
    expect(checked, isTrue);
    handle.dispose();
  });
}
