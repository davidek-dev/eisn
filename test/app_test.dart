import 'package:eisn/app.dart';
import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/navigation_bar.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/morning_routine_repository.dart';
import 'package:eisn/features/plan/data/plan_settings_provider.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/shell/presentation/startup_providers.dart';
import 'package:eisn/features/shell/shell_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'features/plan/fake_training_session_repository.dart';
import 'features/plan/test_plan_settings.dart';
import 'features/settings/fake_settings_repository.dart';

Widget _app({DateTime? now, AccentPalette palette = Palettes.coral}) =>
    ProviderScope(
      key: ValueKey(palette.id),
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          FakeSettingsRepository(palette),
        ),
        planSettingsProvider.overrideWithValue(testPlanSettings),
        // A fixed day, so the tests do not depend on the weekday they run on.
        nowProvider.overrideWithValue(now ?? DateTime(2026, 12, 23, 9)),
        morningRoutineRepositoryProvider.overrideWithValue(
          FakeMorningRoutineRepository(),
        ),
        // The real tasks open the on-disk database.
        preloadTasksProvider.overrideWithValue(const []),
        trainingSessionRepositoryProvider.overrideWithValue(
          FakeTrainingSessionRepository(),
        ),
        trainingLogRepositoryProvider.overrideWithValue(
          FakeTrainingLogRepository(),
        ),
      ],
      child: const EisnApp(),
    );

Finder _icon(EisnIconData icon) =>
    find.byWidgetPredicate((w) => w is EisnIcon && w.icon == icon);

void main() {
  testWidgets('starts on the today view', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('today'), findsOneWidget);
    expect(find.byType(EisnNavigationBar), findsOneWidget);
  });

  testWidgets('uses thin line icons and readable labels for every section', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    for (final (icon, label) in [
      (EisnIcons.plan, 'plan'),
      (EisnIcons.run, 'run'),
      (EisnIcons.strength, 'strength'),
      (EisnIcons.sleep, 'sleep'),
      (EisnIcons.body, 'body'),
    ]) {
      expect(_icon(icon), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('shows the empty state for sections that ship later', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(_icon(EisnIcons.run));
    await tester.pumpAndSettle();

    expect(find.text('coming in v0.3'), findsOneWidget);
  });

  testWidgets('draws the app in coral in both modes', (tester) async {
    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellScaffold));
      expect(
        Theme.of(context).colorScheme.primary,
        brightness == Brightness.dark
            ? EisnColors.darkAccent
            : EisnColors.lightAccent,
      );
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });

  testWidgets('draws the app in the stored theme', (tester) async {
    for (final palette in Palettes.all) {
      for (final brightness in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        await tester.pumpWidget(_app(palette: palette));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(ShellScaffold));
        final scheme = Theme.of(context).colorScheme;
        final roles = palette.of(brightness);
        expect(scheme.primary, roles.accent, reason: palette.id);
        expect(scheme.secondary, roles.secondary, reason: palette.id);
        expect(scheme.tertiary, roles.tertiary, reason: palette.id);
      }
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });

  testWidgets('lets the plan content scroll behind the floating bar', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).extendBody,
      isTrue,
    );
    final bar = tester.getRect(find.byType(EisnNavigationBar));
    final content = tester.getRect(find.byType(ListView));
    expect(content.bottom, greaterThanOrEqualTo(bar.bottom));
  });

  testWidgets('the last row of a long today view clears the floating bar', (
    tester,
  ) async {
    // Monday 21.12.2026 is a rest day with the longest list: the morning
    // routine. Even at 200 % text the end must scroll above the bar.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(now: DateTime(2026, 12, 21, 8)));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -20000));
    await tester.pumpAndSettle();

    final bar = tester.getRect(find.byType(EisnNavigationBar));
    final lastRow = tester.getRect(find.byType(EisnSessionRow).last);
    expect(lastRow.bottom, lessThanOrEqualTo(bar.top));
  });
}
