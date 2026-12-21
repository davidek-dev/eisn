import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import 'location_access.dart';

/// [LocationAccess] on top of the geolocator plugin. Asks for fine
/// location in the foreground only, never for `always`.
class GeolocatorLocationAccess implements LocationAccess {
  @override
  Future<LocationAccessStatus> status() async =>
      _resolve(await Geolocator.checkPermission());

  @override
  Future<LocationAccessStatus> request() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return _resolve(permission);
  }

  static const _channel = MethodChannel('dev.davidek.eisn/notifications');

  @override
  Future<bool> requestNotifications() async {
    try {
      return await _channel.invokeMethod<bool>('request') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  Future<LocationAccessStatus> _resolve(LocationPermission permission) async {
    switch (permission) {
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationAccessStatus.denied;
      case LocationPermission.deniedForever:
        return LocationAccessStatus.deniedForever;
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return await Geolocator.isLocationServiceEnabled()
            ? LocationAccessStatus.granted
            : LocationAccessStatus.serviceOff;
    }
  }
}
