import 'package:eisn/core/design/palette.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/settings/presentation/theme_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_settings_repository.dart';

void main() {
  late FakeSettingsRepository repository;

  setUp(() => repository = FakeSettingsRepository());

  ProviderContainer container() => ProviderContainer.test(
    overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
  );

  test('loads the stored theme', () async {
    repository.palette = Palettes.sea;

    expect(await container().read(themeViewModelProvider.future), Palettes.sea);
  });

  test('selecting shows the theme at once and stores it', () async {
    final c = container();
    await c.read(themeViewModelProvider.future);

    final done = c
        .read(themeViewModelProvider.notifier)
        .select(Palettes.benzol);
    expect(c.read(themeViewModelProvider).value, Palettes.benzol);
    await done;

    expect(repository.palette, Palettes.benzol);
  });

  test('a theme that cannot be stored is taken back', () async {
    final c = container();
    await c.read(themeViewModelProvider.future);
    repository.failSaving = true;

    await c.read(themeViewModelProvider.notifier).select(Palettes.spinel);

    expect(c.read(themeViewModelProvider).value, Palettes.coral);
    expect(repository.palette, Palettes.coral);
  });

  test(
    'stays alive without a listener, so the app keeps its colours',
    () async {
      final c = container();
      await c.read(themeViewModelProvider.future);
      await c.read(themeViewModelProvider.notifier).select(Palettes.olympic);

      await Future<void>.delayed(Duration.zero);

      expect(c.read(themeViewModelProvider).value, Palettes.olympic);
    },
  );
}
