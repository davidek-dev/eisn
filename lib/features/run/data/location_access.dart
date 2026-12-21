/// Where the location permission and the location switch of the phone
/// stand.
enum LocationAccessStatus {
  /// Fine location is allowed while the app is in use. That is all a run
  /// needs: eisn. never asks for background location.
  granted,

  /// Not allowed yet, or denied once. The system dialog can still be shown.
  denied,

  /// Denied for good. Only the system settings can change it.
  deniedForever,

  /// The permission is fine but location is switched off on the phone.
  serviceOff,
}

/// The location permission of the phone. An interface so the app and tests
/// do not depend on the plugin.
abstract interface class LocationAccess {
  Future<LocationAccessStatus> status();

  /// Shows the system permission dialog when it can be shown and returns
  /// the new status.
  Future<LocationAccessStatus> request();

  /// Asks for the notification permission (Android 13 and later), so the
  /// notification of the foreground service is visible. True when granted
  /// or not needed. A refusal does not stop a run.
  Future<bool> requestNotifications();

  /// Opens the location switch of the phone.
  Future<void> openLocationSettings();

  /// Opens the system settings of the app, where a permission denied for
  /// good can be given again.
  Future<void> openAppSettings();
}
