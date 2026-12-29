import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../settings/data/settings_repository.dart';
import '../data/cue_providers.dart';
import '../domain/cue.dart';

part 'cue_settings_view_model.g.dart';

/// The cue settings (EIS-86). Kept alive because the run screen and the
/// guided mode read them when a cue is due and must not wait for a load.
@Riverpod(keepAlive: true)
class CueSettingsViewModel extends _$CueSettingsViewModel {
  @override
  Future<CueSettings> build() =>
      ref.read(settingsRepositoryProvider).loadCueSettings();

  /// Shows [settings] at once and stores them; the previous settings come
  /// back if storing fails.
  Future<void> _apply(CueSettings settings) async {
    final previous = state;
    state = AsyncData(settings);
    try {
      await ref.read(settingsRepositoryProvider).saveCueSettings(settings);
    } on Object {
      state = previous;
    }
  }

  Future<void> setSound(bool on) async =>
      _apply((state.value ?? const CueSettings()).copyWith(sound: on));

  Future<void> setHaptics(bool on) async =>
      _apply((state.value ?? const CueSettings()).copyWith(haptics: on));

  /// Plays [cue] the way a run would, so the user can hear and feel it.
  Future<void> playTest(Cue cue) async {
    final CueSettings settings;
    try {
      settings = await future;
    } on Object {
      return;
    }
    await ref.read(cueServiceProvider).play(cue, settings);
  }
}
