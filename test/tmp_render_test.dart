import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/cues/data/cue_providers.dart';
import 'package:eisn/features/guided/domain/guided_source.dart';
import 'package:eisn/features/guided/presentation/guided_screen.dart';
import 'package:eisn/features/guided/presentation/guided_view_model.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/run/data/run_providers.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/shell/app_router.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'features/cues/fake_cue_service.dart';
import 'features/exercises/test_catalog.dart';
import 'features/plan/fake_training_session_repository.dart';
import 'features/plan/test_plan_settings.dart';
import 'features/settings/fake_settings_repository.dart';

final key = GlobalKey();

class Sessions extends FakeTrainingSessionRepository {
  Sessions({super.sessions});
  @override
  Future<List<TrainingSession>> sessionsOn(DateTime d) => sessionsBetween(
    DateTime(d.year, d.month, d.day),
    DateTime(d.year, d.month, d.day + 1),
  );
}

Future<void> shot(WidgetTester tester, String name) async {
  final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await b.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final b64 = base64Encode(data!.buffer.asUint8List());
    for (var i = 0; i < b64.length; i += 4000) {
      final end = i + 4000 < b64.length ? i + 4000 : b64.length;
      stdout.writeln('IMG|$name|${b64.substring(i, end)}');
    }
  });
}

void main() {
  late DateTime wall;

  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT']!;
    final dir = '$root/bin/cache/artifacts/material_fonts';
    final roboto = FontLoader('Roboto');
    for (final f in ['Thin', 'Light', 'Regular', 'Medium']) {
      roboto.addFont(
        Future.value(
          ByteData.sublistView(File('$dir/Roboto-$f.ttf').readAsBytesSync()),
        ),
      );
    }
    await roboto.load();
    await (FontLoader('Doto')..addFont(
          Future.value(
            ByteData.sublistView(
              File('assets/fonts/doto/Doto-Variable.ttf').readAsBytesSync(),
            ),
          ),
        ))
        .load();
  });

  Future<void> pump(WidgetTester tester, Widget app, {bool dark = true}) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    wall = DateTime(2026, 12, 18, 9);
    TrainingSession run(int id, int day, bool done) => TrainingSession(
      id: id,
      scheduledAt: DateTime(2026, 12, day),
      kind: SessionKind.run,
      title: 'main run',
      plannedMinutes: 39,
      completedAt: done ? DateTime(2026, 12, day, 9) : null,
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          testCatalogOverride,
          runHistoryProvider.overrideWith((ref) async => const []),
          planSettingsProvider.overrideWithValue(testPlanSettings),
          trainingSessionRepositoryProvider.overrideWithValue(
            Sessions(sessions: [run(1, 15, true), run(2, 16, false)]),
          ),
          trainingLogRepositoryProvider.overrideWithValue(
            FakeTrainingLogRepository(null, {PlanDate(2026, 12, 16)}),
          ),
          morningRoutineRepositoryProvider.overrideWithValue(
            FakeMorningRoutineRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(),
          ),
          cueServiceProvider.overrideWithValue(FakeCueService()),
          guidedClockProvider.overrideWithValue(() => wall),
          nowProvider.overrideWithValue(DateTime(2026, 12, 18, 9)),
        ],
        child: RepaintBoundary(key: key, child: app),
      ),
    );
    await tester.pumpAndSettle();
  }

  ThemeData font(ThemeData t) =>
      t.copyWith(textTheme: t.textTheme.apply(fontFamily: 'Roboto'));

  Widget routed(String location, {bool dark = true}) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: font(dark ? EisnTheme.dark() : EisnTheme.light()),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: buildAppRouter(
      initialLocation: location,
      showGallery: false,
    ),
  );

  for (final (name, location, dark) in [
    ('plan', '/plan', true),
    ('plan_light', '/plan', false),
    ('month', '/plan/month', true),
    ('strength', '/strength', true),
  ]) {
    testWidgets(name, (tester) async {
      await pump(tester, routed(location, dark: dark));
      await shot(tester, name);
    });
  }

  testWidgets('days', (tester) async {
    await pump(tester, routed('/plan'));
    await tester.tap(find.bySemanticsLabel(RegExp('^thursday, december 17')));
    await tester.pumpAndSettle();
    await shot(tester, 'past');
    await tester.tap(find.bySemanticsLabel(RegExp('^sunday, december 20')));
    await tester.pumpAndSettle();
    await shot(tester, 'upcoming');
  });

  testWidgets('guided', (tester) async {
    await pump(
      tester,
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: font(EisnTheme.dark()),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const GuidedScreen(source: GuidedSource.routine),
      ),
    );
    await shot(tester, 'guided_overview');
    await tester.tap(find.text('start'));
    await tester.pump();
    Future<void> run(int n) async {
      for (var i = 0; i < n; i++) {
        wall = wall.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
    }

    await run(30);
    await shot(tester, 'guided_work');
    await run(45);
    await shot(tester, 'guided_rest');
    await run(3000);
    await tester.pumpAndSettle();
    await shot(tester, 'guided_done');
  });
}
