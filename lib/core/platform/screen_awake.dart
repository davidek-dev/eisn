import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'screen_awake.g.dart';

/// Keeps the screen on while a training needs to be read hands-free.
abstract interface class ScreenAwake {
  Future<void> keepOn({required bool on});
}

/// Asks the Android activity (`MainActivity.kt`) to hold the screen on. No
/// permission is needed. Other platforms do nothing.
class PlatformScreenAwake implements ScreenAwake {
  const PlatformScreenAwake();

  static const _channel = MethodChannel('dev.davidek.eisn/screen');

  @override
  Future<void> keepOn({required bool on}) async {
    try {
      await _channel.invokeMethod<void>('keepOn', on);
    } on MissingPluginException {
      // Not on Android: the screen follows the system timeout.
    } on PlatformException {
      // The training works without it.
    }
  }
}

@Riverpod(keepAlive: true)
ScreenAwake screenAwake(Ref ref) => const PlatformScreenAwake();
