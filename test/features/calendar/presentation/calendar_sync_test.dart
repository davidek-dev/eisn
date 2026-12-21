import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/database/database_provider.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/calendar/data/calendar_gateway_provider.dart';
import 'package:eisn/features/calendar/data/calendar_settings_store.dart';
import 'package:eisn/features/calendar/presentation/calendar_conflict_hint.dart';
import 'package:eisn/features/calendar/presentation/calendar_sync_provider.dart';
import 'package:eisn/features/calendar/presentation/calendar_sync_section.dart';
import 'package:eisn/features/calendar/presentation/calendar_sync_view_model.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../plan/test_plan_settings.dart';
import '../fake_calendar_gateway.dart';

void main() {
  // Monday 21.12.2026. The next runs are Tuesday to Thursday and the
  // weekend.
  final now = DateTime(2026, 12, 21, 9);
  late AppDatabase db;
  late FakeCalendarGateway gateway;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    gateway = FakeCalendarGateway();
  });

  tearDown(() => db.close());

  List<Override> overrides() => [
    appDatabaseProvider.overrideWithValue(db),
    calendarGatewayProvider.overrideWithValue(gateway),
    planSettingsProvider.overrideWithValue(testPlanSettings),
    nowProvider.overrideWithValue(now),
  ];

  ProviderContainer container() {
    final c = ProviderContainer.test(overrides: overrides());
    c.listen(calendarSyncViewModelProvider, (_, _) {});
    c.listen(calendarSyncProvider, (_, _) {});
    return c;
  }

  group('view model', () {
    test('starts off and asks for nothing', () async {
      final c = container();
      final state = await c.read(calendarSyncViewModelProvider.future);

      expect(state.settings.enabled, isFalse);
      expect(gateway.requestCount, 0);
      expect(await c.read(calendarSyncProvider.future), isNull);
      expect(gateway.stored, isEmpty);
    });

    test('switching on asks, picks the primary calendar and syncs', () async {
      gateway.access = false;
      final c = container();
      await c.read(calendarSyncViewModelProvider.future);

      await c.read(calendarSyncViewModelProvider.notifier).setEnabled(true);
      await c.read(calendarSyncProvider.future);

      expect(gateway.requestCount, 1);
      final settings = await c.read(calendarSettingsStoreProvider.future);
      expect(settings.enabled, isTrue);
      expect(settings.calendarId, 'cal-1');
      expect(gateway.stored, hasLength(5));
    });

    test('a denied permission stays off and offers the settings', () async {
      gateway
        ..access = false
        ..grantOnRequest = false;
      final c = container();
      await c.read(calendarSyncViewModelProvider.future);

      await c.read(calendarSyncViewModelProvider.notifier).setEnabled(true);

      final state = await c.read(calendarSyncViewModelProvider.future);
      expect(state.accessDenied, isTrue);
      expect(state.settings.enabled, isFalse);
      expect(gateway.stored, isEmpty);

      await c.read(calendarSyncViewModelProvider.notifier).openAppSettings();
      expect(gateway.settingsOpened, 1);
    });

    test('switching off removes the events it created only', () async {
      final foreign = gateway.addForeign(
        title: 'dentist',
        start: DateTime(2026, 12, 22, 7),
        end: DateTime(2026, 12, 22, 8),
      );
      final c = container();
      final model = c.read(calendarSyncViewModelProvider.notifier);
      await c.read(calendarSyncViewModelProvider.future);
      await model.setEnabled(true);
      await c.read(calendarSyncProvider.future);
      expect(gateway.stored, hasLength(6));

      await model.setEnabled(false);

      expect(gateway.stored.keys, [foreign]);
      expect(await c.read(calendarSyncProvider.future), isNull);
    });

    test('creates the local calendar and chooses it', () async {
      final c = container();
      final model = c.read(calendarSyncViewModelProvider.notifier);
      await c.read(calendarSyncViewModelProvider.future);

      await model.createLocalCalendar();

      final settings = await c.read(calendarSettingsStoreProvider.future);
      expect(settings.calendarId, startsWith('local-'));
      expect(gateway.calendarList.last.name, 'eisn.');
    });

    test('a new start time rewrites the events', () async {
      final c = container();
      final model = c.read(calendarSyncViewModelProvider.notifier);
      await c.read(calendarSyncViewModelProvider.future);
      await model.setEnabled(true);
      await c.read(calendarSyncProvider.future);

      await model.setStartMinutes(18 * 60);
      final result = await c.read(calendarSyncProvider.future);

      expect(result!.updated, 5);
      expect(gateway.stored.values.every((e) => e.start.hour == 18), isTrue);
    });
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp(
          theme: EisnTheme.light(Palettes.coral),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('section', () {
    testWidgets('explains the events and starts off', (tester) async {
      await pump(tester, const CalendarSyncSection());

      expect(find.text('calendar'), findsOneWidget);
      expect(
        find.textContaining('only changes events it created itself'),
        findsOneWidget,
      );
      expect(find.text('start time'), findsNothing);
      expect(gateway.requestCount, 0);
    });

    testWidgets('switching on shows the calendars and start time', (
      tester,
    ) async {
      await tester.runAsync(() async {});
      await pump(tester, const CalendarSyncSection());

      await tester.tap(find.text('add planned sessions to my calendar'));
      await tester.pumpAndSettle();

      expect(find.text('calendar for the events'), findsOneWidget);
      expect(find.textContaining('david@example.com'), findsOneWidget);
      expect(find.text('start time'), findsOneWidget);
      expect(find.text('07:00'), findsOneWidget);
      expect(find.text('create calendar "eisn."'), findsOneWidget);
    });

    testWidgets('a denied permission shows the way to the settings', (
      tester,
    ) async {
      gateway
        ..access = false
        ..grantOnRequest = false;
      await pump(tester, const CalendarSyncSection());

      await tester.tap(find.text('add planned sessions to my calendar'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Calendar access was not granted'),
        findsOneWidget,
      );
      await tester.tap(find.text('open settings'));
      await tester.pumpAndSettle();
      expect(gateway.settingsOpened, 1);
    });
  });

  group('conflict hint', () {
    final tuesday = PlanDate(2026, 12, 22);

    Future<void> pumpHint(WidgetTester tester, {bool enabled = true}) async {
      await db
          .into(db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: 'calendar.enabled',
              value: '$enabled',
            ),
          );
      await db
          .into(db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: 'calendar.calendarId',
              value: 'cal-1',
            ),
          );
      await pump(
        tester,
        CalendarConflictHint(monday: PlanDate(2026, 12, 21), day: tuesday),
      );
    }

    testWidgets('names the overlapping event and moves nothing', (
      tester,
    ) async {
      gateway.addForeign(
        title: 'dentist',
        start: DateTime(2026, 12, 22, 6, 30),
        end: DateTime(2026, 12, 22, 7, 30),
      );
      await pumpHint(tester);

      expect(find.text('overlaps dentist, 06:30 to 07:30'), findsOneWidget);
      expect(gateway.writes, isEmpty);
    });

    testWidgets('shows nothing without an overlap or with the sync off', (
      tester,
    ) async {
      gateway.addForeign(
        title: 'lunch',
        start: DateTime(2026, 12, 22, 12),
        end: DateTime(2026, 12, 22, 13),
      );
      await pumpHint(tester);
      expect(find.textContaining('overlaps'), findsNothing);
    });

    testWidgets('shows nothing while the sync is off', (tester) async {
      gateway.addForeign(
        title: 'dentist',
        start: DateTime(2026, 12, 22, 6, 30),
        end: DateTime(2026, 12, 22, 7, 30),
      );
      await pumpHint(tester, enabled: false);
      expect(find.textContaining('overlaps'), findsNothing);
    });
  });
}
