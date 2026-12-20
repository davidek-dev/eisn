import 'dart:async';

import 'package:eisn/core/design/palette.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/settings/presentation/theme_startup.dart';
import 'package:eisn/features/settings/presentation/theme_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_settings_repository.dart';

class _Stalled extends FakeSettingsRepository {
  @override
  Future<AccentPalette> loadPalette() => Completer<AccentPalette>().future;
}

class _Failing extends FakeSettingsRepository {
  @override
  Future<AccentPalette> loadPalette() => Future.error(StateError('no db'));
}

void main() {
  ProviderContainer container(SettingsRepository r) => ProviderContainer.test(
    overrides: [settingsRepositoryProvider.overrideWithValue(r)],
  );

  test('has the stored theme ready when the read succeeds', () async {
    final c = container(FakeSettingsRepository(Palettes.sea));
    await loadThemeBeforeFirstFrame(c);
    expect(c.read(themeViewModelProvider).value, Palettes.sea);
  });

  test('gives up on a stalled read and starts with the default', () async {
    final c = container(_Stalled());
    await loadThemeBeforeFirstFrame(
      c,
      timeout: const Duration(milliseconds: 10),
    );
    expect(c.read(themeViewModelProvider).value, isNull);
  });

  test('a failed read does not stop the start', () async {
    final c = container(_Failing());
    await loadThemeBeforeFirstFrame(c);
    expect(c.read(themeViewModelProvider).hasError, isTrue);
  });

  test('the timeout is short', () {
    expect(themeLoadTimeout, lessThanOrEqualTo(const Duration(seconds: 2)));
  });
}
