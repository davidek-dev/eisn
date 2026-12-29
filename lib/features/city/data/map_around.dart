import 'dart:math' as math;
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../run/data/run_repository.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/city_map.dart';
import 'city_providers.dart';

part 'map_around.g.dart';

/// Whether the user allowed map tiles, see ADR 0007.
@riverpod
Future<bool> mapOnline(Ref ref) =>
    ref.watch(settingsRepositoryProvider).loadMapOnline();

/// The map around a stored run, for the app itself: nothing is cut off.
/// Null when the user has not allowed the map, the run has no route or the
/// map cannot be loaded. Location data: never log it.
@riverpod
Future<({CityMap map, Ground ground})?> mapAround(Ref ref, int runId) async {
  if (!await ref.watch(mapOnlineProvider.future)) return null;
  final route = await ref.watch(runRepositoryProvider).route(runId);
  if (route.length < 2) return null;
  var south = 90.0, north = -90.0, west = 180.0, east = -180.0;
  for (final p in route) {
    south = math.min(south, p.latitude);
    north = math.max(north, p.latitude);
    west = math.min(west, p.longitude);
    east = math.max(east, p.longitude);
  }
  final ground = Ground((lat: (south + north) / 2, lon: (west + east) / 2));
  final (x, y) = ground.meters((lat: north, lon: east));
  final source = ref.watch(mapTilesProvider);
  try {
    final ids = ground.tilesFor(math.max(x.abs(), y.abs()) * 1.4 + 100);
    final tiles = <TileId, Uint8List>{};
    for (var i = 0; i < ids.length; i += 4) {
      final some = ids.sublist(i, math.min(i + 4, ids.length));
      tiles.addAll(
        Map.fromIterables(
          some,
          await Future.wait([for (final id in some) source.load(id)]),
        ),
      );
    }
    return (map: CityMap.read(tiles, ground), ground: ground);
  } on Object {
    // Without internet the route stands alone.
    return null;
  }
}
