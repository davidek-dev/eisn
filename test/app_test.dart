import 'package:eisn/app.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'features/plan/fake_training_session_repository.dart';

Widget _app() => ProviderScope(
  overrides: [
    trainingSessionRepositoryProvider.overrideWithValue(
      FakeTrainingSessionRepository(),
    ),
  ],
  child: const EisnApp(),
);

void main() {
  testWidgets('starts on the today view', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('shows the empty state for sections that ship later', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.directions_run));
    await tester.pumpAndSettle();

    expect(find.text('coming in v0.3'), findsOneWidget);
  });
}
