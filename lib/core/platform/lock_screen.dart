import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lock_screen.g.dart';

/// Lets the running app stay visible on top of the lock screen.
abstract interface class LockScreen {
  Future<void> showApp({required bool on});
}

/// Asks the Android activity (`MainActivity.kt`) to stay above the lock
/// screen. The phone stays locked. No permission is needed. Other platforms
/// and Android 8.0 do nothing.
class PlatformLockScreen implements LockScreen {
  const PlatformLockScreen();

  static const _channel = MethodChannel('dev.davidek.eisn/screen');

  @override
  Future<void> showApp({required bool on}) async {
    try {
      await _channel.invokeMethod<void>('showOverLock', on);
    } on MissingPluginException {
      // Not on Android: the lock screen covers the app.
    } on PlatformException {
      // The run is tracked without it.
    }
  }
}

@Riverpod(keepAlive: true)
LockScreen lockScreen(Ref ref) => const PlatformLockScreen();
