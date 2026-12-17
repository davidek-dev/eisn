import 'package:eisn/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('starts on the today view', (tester) async {
    await tester.pumpWidget(const EisnApp());
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('shows the empty state for sections that ship later',
      (tester) async {
    await tester.pumpWidget(const EisnApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.directions_run));
    await tester.pumpAndSettle();

    expect(find.text('coming in v0.3'), findsOneWidget);
  });
}
