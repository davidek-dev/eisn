import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/run/data/location_access.dart';
import 'package:eisn/features/run/presentation/location_permission_flow.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';

void main() {
  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        theme: EisnTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    return ctx;
  }

  Future<bool> run(WidgetTester tester, FakeLocationAccess access) async {
    final ctx = await pumpHost(tester);
    return ensureLocationForRun(ctx, access);
  }

  testWidgets('granted: no dialog, notifications are requested', (
    tester,
  ) async {
    final access = FakeLocationAccess(LocationAccessStatus.granted);

    final ok = await run(tester, access);

    expect(ok, isTrue);
    expect(access.requests, 0);
    expect(access.notificationRequests, 1);
  });

  testWidgets('denied: explains first, then asks the system', (tester) async {
    final access = FakeLocationAccess(
      LocationAccessStatus.denied,
      afterRequest: LocationAccessStatus.granted,
    );

    final ctx = await pumpHost(tester);
    final future = ensureLocationForRun(ctx, access);
    await tester.pumpAndSettle();
    expect(find.textContaining('only while a run is going'), findsOneWidget);
    expect(access.requests, 0);
    await tester.tap(find.text('continue'));
    await tester.pumpAndSettle();

    expect(await future, isTrue);
    expect(access.requests, 1);
  });

  testWidgets('denied and declined: the system is not asked', (tester) async {
    final access = FakeLocationAccess(LocationAccessStatus.denied);

    final ctx = await pumpHost(tester);
    final future = ensureLocationForRun(ctx, access);
    await tester.pumpAndSettle();
    await tester.tap(find.text('not now'));
    await tester.pumpAndSettle();

    expect(await future, isFalse);
    expect(access.requests, 0);
  });

  testWidgets('denied for good: offers the app settings', (tester) async {
    final access = FakeLocationAccess(LocationAccessStatus.deniedForever);

    final ctx = await pumpHost(tester);
    final future = ensureLocationForRun(ctx, access);
    await tester.pumpAndSettle();
    await tester.tap(find.text('open settings'));
    await tester.pumpAndSettle();

    expect(await future, isFalse);
    expect(access.appSettingsOpened, 1);
    expect(access.requests, 0);
  });

  testWidgets('location switched off: offers the location settings', (
    tester,
  ) async {
    final access = FakeLocationAccess(LocationAccessStatus.serviceOff);

    final ctx = await pumpHost(tester);
    final future = ensureLocationForRun(ctx, access);
    await tester.pumpAndSettle();
    await tester.tap(find.text('open settings'));
    await tester.pumpAndSettle();

    expect(await future, isFalse);
    expect(access.locationSettingsOpened, 1);
  });
}
