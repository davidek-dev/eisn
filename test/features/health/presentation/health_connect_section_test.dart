import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/health/data/health_data_source.dart';
import 'package:eisn/features/health/data/health_data_source_provider.dart';
import 'package:eisn/features/health/domain/body_and_sleep.dart';
import 'package:eisn/features/health/domain/health_workout.dart';
import 'package:eisn/features/health/presentation/health_connect_section.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../plan/test_plan_settings.dart';
import '../fake_health_data_source.dart';

Future<void> _pump(WidgetTester tester, FakeHealthDataSource source) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        healthDataSourceProvider.overrideWithValue(source),
        planSettingsProvider.overrideWithValue(testPlanSettings),
        nowProvider.overrideWithValue(DateTime(2026, 12, 17, 9)),
      ],
      child: MaterialApp(
        theme: EisnTheme.light(Palettes.coral),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: HealthConnectSection()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows nothing where Health Connect does not exist', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeHealthDataSource(availabilityValue: HealthAvailability.unavailable),
    );

    expect(find.text('health connect'), findsNothing);
    expect(find.text('connect'), findsNothing);
  });

  testWidgets('explains what is read before asking, then connects', (
    tester,
  ) async {
    final source = FakeHealthDataSource();
    await _pump(tester, source);

    expect(find.text('health connect'), findsOneWidget);
    expect(find.textContaining('only reads, never writes'), findsOneWidget);
    expect(source.requestCount, 0);

    await tester.tap(find.text('connect'));
    await tester.pumpAndSettle();

    expect(source.requestCount, 1);
    expect(find.text('runs, last 7 days'), findsOneWidget);
    expect(find.text('connect'), findsNothing);
  });

  testWidgets('says so when access was not granted and offers it again', (
    tester,
  ) async {
    await _pump(tester, FakeHealthDataSource(grantOnRequest: false));

    await tester.tap(find.text('connect'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Access was not granted'), findsOneWidget);
    expect(find.text('connect'), findsOneWidget);
  });

  testWidgets('offers the install when Health Connect needs an update', (
    tester,
  ) async {
    final source = FakeHealthDataSource(
      availabilityValue: HealthAvailability.updateRequired,
    );
    await _pump(tester, source);

    expect(find.textContaining('missing or out of date'), findsOneWidget);

    await tester.tap(find.text('get health connect'));
    await tester.pump();

    expect(source.installCount, 1);
  });

  testWidgets('shows the recent data once connected', (tester) async {
    await _pump(
      tester,
      FakeHealthDataSource(
        access: true,
        workoutList: [
          HealthWorkout(
            uuid: 'a',
            start: DateTime(2026, 12, 15, 7),
            end: DateTime(2026, 12, 15, 7, 30),
            kind: WorkoutKind.run,
            sourceName: 'test.source',
          ),
        ],
        weightList: [
          WeightSample(measuredAt: DateTime(2026, 12, 16), kilograms: 71.4),
        ],
        bodyFatList: [
          BodyFatSample(measuredAt: DateTime(2026, 12, 16), percent: 18.5),
        ],
        sleepList: [
          SleepSession(
            start: DateTime(2026, 12, 16, 23),
            end: DateTime(2026, 12, 17, 6, 30),
          ),
        ],
      ),
    );

    expect(find.text('1 of 3 planned runs found'), findsOneWidget);
    expect(find.text('71.4 kg, 18.5 % body fat'), findsOneWidget);
    expect(find.text('7 h 30 min'), findsOneWidget);
    expect(find.text('refresh'), findsOneWidget);
  });

  testWidgets('says no data yet when nothing was shared', (tester) async {
    await _pump(tester, FakeHealthDataSource(access: true));

    expect(find.text('no data yet'), findsNWidgets(2));
  });
}
