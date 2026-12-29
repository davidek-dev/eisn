import 'dart:ui' show Color;

import 'package:geolocator/geolocator.dart';

import '../domain/position_fix.dart';

/// Texts of the notification that the foreground service shows during a
/// run. Passed in because the data layer has no access to the l10n strings.
class RunNotificationText {
  const RunNotificationText({
    required this.title,
    required this.body,
    required this.channelName,
    this.color,
  });

  final String title;
  final String body;
  final String channelName;

  /// The accent of the chosen colour theme.
  final Color? color;
}

/// Turns a platform [Position] into a [PositionFix].
///
/// Clock contract (EIS-85): `time` is the platform fix timestamp, and the
/// run tracker uses the same value as `now` when it feeds the fix to the
/// session, so both come from one clock.
PositionFix fixFromPosition(Position position) => PositionFix(
  latitude: position.latitude,
  longitude: position.longitude,
  time: position.timestamp,
  accuracyMeters: position.accuracy > 0 ? position.accuracy : null,
  altitudeMeters: position.altitude,
);

/// Fixes from the phone's location provider, about once per second.
///
/// Listening to [fixes] starts an Android foreground service of type
/// `location` with an ongoing notification; cancelling the subscription
/// stops it. The app asks for foreground location only, so a run starts
/// while the app is on screen and the service keeps it alive when the
/// screen goes off. Each call of [fixes] returns a new stream.
///
/// Location is health data: this class never logs or stores a fix.
class GeolocatorPositionSource implements PositionSource {
  GeolocatorPositionSource({required this.notification});

  final RunNotificationText notification;

  @override
  Stream<PositionFix> get fixes => Geolocator.getPositionStream(
    locationSettings: AndroidSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
      // The spike filter of the run session needs dense fixes (EIS-84).
      intervalDuration: const Duration(seconds: 1),
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: notification.title,
        notificationText: notification.body,
        notificationChannelName: notification.channelName,
        notificationIcon: const AndroidResource(name: 'ic_launcher_monochrome'),
        color: notification.color,
        enableWakeLock: true,
        setOngoing: true,
      ),
    ),
  ).map(fixFromPosition);
}
