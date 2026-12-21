import 'dart:async';

import 'package:eisn/features/run/data/location_access.dart';
import 'package:eisn/features/run/domain/position_fix.dart';

/// A position source the test pushes fixes into. Counts listeners so tests
/// can check that the foreground service (the subscription) is stopped.
class FakePositionSource implements PositionSource {
  int listens = 0;
  int cancels = 0;

  late final _c = StreamController<PositionFix>(
    sync: true,
    onListen: () => listens++,
    onCancel: () => cancels++,
  );

  bool get listening => listens > cancels;

  void emit(PositionFix fix) => _c.add(fix);

  void fail(Object error) => _c.addError(error);

  @override
  Stream<PositionFix> get fixes => _c.stream;
}

class FakeLocationAccess implements LocationAccess {
  FakeLocationAccess(this.current, {this.afterRequest});

  LocationAccessStatus current;

  /// Status after the system dialog, if it is shown.
  LocationAccessStatus? afterRequest;
  int requests = 0;
  int notificationRequests = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<LocationAccessStatus> status() async => current;

  @override
  Future<LocationAccessStatus> request() async {
    requests++;
    return current = afterRequest ?? current;
  }

  @override
  Future<bool> requestNotifications() async {
    notificationRequests++;
    return true;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened++;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened++;
}
