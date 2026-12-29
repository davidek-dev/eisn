import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/city_map.dart';
import '../domain/shown_route.dart';
import 'city_studio.dart';
import 'map_tiles.dart';
import 'picture_share.dart';

part 'city_providers.g.dart';

/// Override in tests with a fake.
@Riverpod(keepAlive: true)
MapTiles mapTiles(Ref ref) => OpenFreeMapTiles();

@riverpod
PictureShare pictureShare(Ref ref) => const DevicePictureShare();

/// Opens a [CityStudio] for a route. Override in tests with a fake.
typedef OpenCityStudio =
    Future<CityStudio> Function(ShownRoute route, Map<TileId, Uint8List> tiles);

@riverpod
OpenCityStudio openCityStudio(Ref ref) => IsolateCityStudio.open;
