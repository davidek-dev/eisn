import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

part 'guided_providers.g.dart';

/// Keeps the screen on while a guided session runs, so the step stays
/// readable at arm's length. Never throws: a failing wakelock must not
/// stop a session.
abstract interface class ScreenAwake {
  Future<void> hold();
  Future<void> release();
}

/// [ScreenAwake] of the phone, through `wakelock_plus`.
class WakelockScreenAwake implements ScreenAwake {
  @override
  Future<void> hold() => _guard(() => WakelockPlus.enable());

  @override
  Future<void> release() => _guard(() => WakelockPlus.disable());

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // The screen may dim; the session itself goes on.
    }
  }
}

@Riverpod(keepAlive: true)
ScreenAwake screenAwake(Ref ref) => WakelockScreenAwake();

/// The current time of a guided session. Override in tests.
@Riverpod(keepAlive: true)
DateTime Function() guidedClock(Ref ref) => DateTime.now;
