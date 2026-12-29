import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/city/data/city_providers.dart';
import 'package:eisn/features/city/presentation/same_way_screen.dart';
import 'package:eisn/features/goals/data/goals_provider.dart';
import 'package:eisn/features/run/data/run_providers.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/fake_settings_repository.dart';
import 'city_sample.dart';

final _runs = [
  for (final (id, minutes, km) in [
    (3, 30, 5.0),
    (2, 33, 5.0),
    (1, 36, 5.0),
    // Another way: much shorter.
    (4, 12, 2.0),
  ])
    RunSummary(
      id: id,
      startedAt: DateTime(2026, 12, id, 9),
      finishedAt: DateTime(2026, 12, id, 10),
      movingTime: Duration(minutes: minutes),
      distanceMeters: km * 1000,
      hasRoute: true,
    ),
];

class _Repository implements RunRepository {
  @override
  Future<RunSummary?> run(int id) async => _runs.firstWhere((r) => r.id == id);

  @override
  Future<List<PositionFix>> route(int id) async {
    final run = _runs.firstWhere((r) => r.id == id);
    final way = sampleRoute();
    return [
      for (final (i, p) in way.indexed)
        PositionFix(
          latitude: p.lat,
          longitude: p.lon,
          time: run.startedAt.add(run.movingTime * (i / way.length)),
        ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeSettingsRepository settings;
  late SampleTiles tiles;

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    tester.view
      ..physicalSize = const Size(1080, 3000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runRepositoryProvider.overrideWithValue(_Repository()),
          runHistoryProvider.overrideWith((ref) async => _runs),
          settingsRepositoryProvider.overrideWithValue(settings),
          mapTilesProvider.overrideWithValue(tiles),
        ],
        child: MaterialApp(
          theme: EisnTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: SameWayScreen(id: 3, onClose: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    settings = FakeSettingsRepository();
    tiles = SampleTiles();
  });

  testWidgets('compares the run with the first on the same way', (
    tester,
  ) async {
    await pump(tester);
    // Three of the four runs.
    expect(find.text('3'), findsOneWidget);
    expect(find.text('your best'), findsOneWidget);
    expect(find.text('6:00'), findsOneWidget);
    // After 21 of 30 minutes: 3500 m against 2917 m.
    expect(find.textContaining('+58', findRichText: true), findsWidgets);

    // The first run is held against nothing.
    await tester.tap(find.bySemanticsLabel(RegExp('December 1,')));
    await tester.pumpAndSettle();
    expect(find.textContaining('your first here'), findsOneWidget);
    expect(find.text('7:12'), findsOneWidget);
  });

  testWidgets('loads the map only when allowed', (tester) async {
    await pump(tester);
    expect(tiles.asked, isEmpty);

    await tester.tap(find.text('show the map'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('load the map'));
    await tester.pumpAndSettle();

    expect(settings.mapOnline, isTrue);
    expect(tiles.asked, isNotEmpty);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
  });

  testWidgets('fits with large text', (tester) async {
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  test('the same way does not depend on the direction or the pace', () async {
    final container = ProviderContainer(
      overrides: [
        runRepositoryProvider.overrideWithValue(_Repository()),
        runHistoryProvider.overrideWith((ref) async => _runs),
      ],
    );
    addTearDown(container.dispose);
    final same = await container.read(sameWayRunsProvider(1).future);
    expect(same.map((r) => r.id), [1, 2, 3]);
  });
}
