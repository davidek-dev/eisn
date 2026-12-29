import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/city/data/city_providers.dart';
import 'package:eisn/features/city/domain/clay_card.dart';
import 'package:eisn/features/city/presentation/share_run_screen.dart';
import 'package:eisn/features/run/data/run_repository.dart';
import 'package:eisn/features/run/domain/position_fix.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/fake_settings_repository.dart';
import 'city_sample.dart';

class _Runs implements RunRepository {
  _Runs({this.empty = false});
  final bool empty;
  static final start = DateTime(2026, 12, 20, 9);

  @override
  Future<RunSummary?> run(int id) async => RunSummary(
    id: id,
    startedAt: start,
    finishedAt: start.add(const Duration(minutes: 40)),
    movingTime: const Duration(minutes: 40),
    distanceMeters: 5240,
    hasRoute: !empty,
  );

  @override
  Future<List<PositionFix>> route(int id) async => empty
      ? const []
      : [
          for (final (i, p) in sampleRoute().indexed)
            PositionFix(
              latitude: p.lat,
              longitude: p.lon,
              time: start.add(Duration(seconds: i * 3)),
            ),
        ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeSettingsRepository settings;
  late SampleTiles tiles;
  late QuickStudio studio;
  late FakePictureShare share;

  setUp(() {
    settings = FakeSettingsRepository();
    tiles = SampleTiles();
    studio = QuickStudio();
    share = FakePictureShare();
  });

  /// Pictures are decoded outside the fake time of a test.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> pump(
    WidgetTester tester, {
    bool empty = false,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runRepositoryProvider.overrideWithValue(_Runs(empty: empty)),
          settingsRepositoryProvider.overrideWithValue(settings),
          mapTilesProvider.overrideWithValue(tiles),
          openCityStudioProvider.overrideWithValue((_, _) async => studio),
          pictureShareProvider.overrideWithValue(share),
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
          home: ShareRunScreen(id: 1, onClose: () {}),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('loads nothing before the user allows the map', (tester) async {
    await pump(tester);
    expect(tiles.asked, isEmpty);
    expect(find.text('load the map'), findsOneWidget);

    await tester.tap(find.text('load the map'));
    await settle(tester);

    expect(settings.mapOnline, isTrue);
    expect(tiles.asked, isNotEmpty);
    expect(studio.shots, isNotEmpty);
    // The opening ends with everything standing.
    expect(studio.shots.last.rise, 1);
    expect(studio.shots.last.drawn, 1);
    expect(studio.shots.last.km, '5.24');
  });

  testWidgets('shares a picture, and changes how it looks', (tester) async {
    settings.mapOnline = true;
    await pump(tester);

    await tester.tap(find.text('close'));
    await settle(tester);
    expect(studio.shots.last.frame, ShareFrame.near);

    await tester.tap(find.text('share').last);
    await settle(tester);
    expect(share.shared, hasLength(1));
    // A PNG file.
    expect(share.shared.single.sublist(1, 4), 'PNG'.codeUnits);
    expect(studio.shots.last.fine, 2);

    await tester.pumpWidget(const SizedBox());
    expect(studio.closed, isTrue);
  });

  testWidgets('says so without internet, and tries again', (tester) async {
    settings.mapOnline = true;
    tiles.fail = true;
    await pump(tester);
    expect(find.textContaining('did not load'), findsOneWidget);

    tiles.fail = false;
    await tester.tap(find.text('try again'));
    await settle(tester);
    expect(studio.shots, isNotEmpty);
  });

  testWidgets('a run without a route has no picture', (tester) async {
    await pump(tester, empty: true);
    expect(find.textContaining('no way'), findsOneWidget);
    expect(tiles.asked, isEmpty);
  });

  testWidgets('fits with large text', (tester) async {
    settings.mapOnline = true;
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
