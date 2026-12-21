import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/cues/data/cue_providers.dart';
import 'package:eisn/features/cues/domain/cue.dart';
import 'package:eisn/features/cues/presentation/cue_settings_section.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/fake_settings_repository.dart';
import 'fake_cue_service.dart';

void main() {
  late FakeSettingsRepository repository;
  late FakeCueService cues;

  Future<void> pump(WidgetTester tester) async {
    repository = FakeSettingsRepository();
    cues = FakeCueService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          cueServiceProvider.overrideWithValue(cues),
        ],
        child: MaterialApp(
          theme: EisnTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: CueSettingsSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('switches are on by default and store a change', (tester) async {
    await pump(tester);

    expect(
      tester
          .widgetList<EisnSwitch>(find.byType(EisnSwitch))
          .map((s) => s.value),
      [true, true],
    );

    await tester.tap(find.text('bell sound'));
    await tester.pumpAndSettle();

    expect(repository.cueSettings, const CueSettings(sound: false));
  });

  testWidgets('the try buttons play the cue with the current settings', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('vibration'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('walk'));
    await tester.tap(find.text('finish'));

    expect(cues.played, [
      (Cue.walk, const CueSettings(haptics: false)),
      (Cue.finish, const CueSettings(haptics: false)),
    ]);
  });

  testWidgets('a failed save puts the switch back', (tester) async {
    await pump(tester);
    repository.failSaving = true;

    await tester.tap(find.text('bell sound'));
    await tester.pumpAndSettle();

    expect(
      tester.widgetList<EisnSwitch>(find.byType(EisnSwitch)).first.value,
      isTrue,
    );
  });
}
