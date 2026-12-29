import 'dart:math' as math;
import 'dart:typed_data';

import 'vector_tile.dart';

/// A place on earth. Location data: never log it.
typedef Place = ({double lat, double lon});

/// Address of a map tile.
typedef TileId = ({int z, int x, int y});

/// A flat piece of the world around [centre], in metres: x to the east, y
/// to the south.
final class Ground {
  Ground(this.centre);

  final Place centre;

  static const _around = 40075016.686;

  late final double _squeeze = math.cos(centre.lat * math.pi / 180);

  static double _tx(double lon, int z) => (lon + 180) / 360 * (1 << z);
  static double _ty(double lat, int z) {
    final r = lat * math.pi / 180;
    final up = math.log(math.tan(r) + 1 / math.cos(r));
    return (1 - up / math.pi) / 2 * (1 << z);
  }

  /// Metres across one tile at this latitude.
  double tileMeters(int z) => _around / (1 << z) * _squeeze;

  (double, double) meters(Place p) {
    final m = tileMeters(0);
    return (
      (_tx(p.lon, 0) - _tx(centre.lon, 0)) * m,
      (_ty(p.lat, 0) - _ty(centre.lat, 0)) * m,
    );
  }

  /// The other way round: the place at x, y metres from [centre].
  Place placeAt(double x, double y) {
    final m = tileMeters(0);
    final ty = _ty(centre.lat, 0) + y / m;
    final up = math.pi * (1 - 2 * ty);
    return (
      lat: math.atan((math.exp(up) - math.exp(-up)) / 2) * 180 / math.pi,
      lon: (_tx(centre.lon, 0) + x / m) * 360 - 180,
    );
  }

  /// Moves tile units of [tile] to metres.
  Float32List fromTile(Float32List points, TileId tile) {
    final m = tileMeters(tile.z);
    final x0 = tile.x - _tx(centre.lon, tile.z);
    final y0 = tile.y - _ty(centre.lat, tile.z);
    final out = Float32List(points.length);
    for (var i = 0; i + 1 < points.length; i += 2) {
      out[i] = (points[i] + x0) * m;
      out[i + 1] = (points[i + 1] + y0) * m;
    }
    return out;
  }

  /// The tiles that cover a square of [reach] metres to every side of the
  /// point [at]. Close enough to carry buildings, and at most 36 of them.
  List<TileId> tilesFor(double reach, {(double, double) at = (0, 0)}) {
    var z = 14;
    while (z > 12 && reach * 2 > tileMeters(z) * 5) {
      z--;
    }
    final r = reach / tileMeters(z);
    final cx = _tx(centre.lon, z) + at.$1 / tileMeters(z);
    final cy = _ty(centre.lat, z) + at.$2 / tileMeters(z);
    return [
      for (var y = (cy - r).floor(); y <= (cy + r).floor(); y++)
        for (var x = (cx - r).floor(); x <= (cx + r).floor(); x++)
          (z: z, x: x, y: y),
    ];
  }
}

final class CityGreen {
  const CityGreen(this.rings, {required this.wooded});
  final List<Float32List> rings;
  final bool wooded;
}

final class CityRoad {
  const CityRoad(this.line, this.width);
  final Float32List line;

  /// In metres.
  final double width;
}

final class CityBuilding {
  const CityBuilding(this.rings, this.height);
  final List<Float32List> rings;

  /// In metres, null when the map does not say.
  final double? height;
}

/// Buildings, water, parks and ways around a run, in metres.
final class CityMap {
  CityMap({
    this.greens = const [],
    this.waters = const [],
    this.roads = const [],
    this.buildings = const [],
  });

  /// Puts the [tiles] together. The names of layers and classes are those
  /// of the OpenMapTiles schema, which OpenFreeMap serves.
  factory CityMap.read(Map<TileId, Uint8List> tiles, Ground ground) {
    final greens = <CityGreen>[];
    final waters = <List<Float32List>>[];
    final roads = <CityRoad>[];
    final buildings = <CityBuilding>[];
    for (final MapEntry(key: tile, value: bytes) in tiles.entries) {
      final layers = readVectorTile(bytes, const {
        'building',
        'water',
        'landcover',
        'landuse',
        'transportation',
      });
      List<Float32List> place(TileFeature f) => [
        for (final p in f.parts) ground.fromTile(p, tile),
      ];
      Iterable<TileFeature> areas(String layer) => (layers[layer] ?? const [])
          .where((f) => f.shape == TileShape.area && f.parts.isNotEmpty);

      for (final f in areas('landcover')) {
        final kind = f.tags['class'];
        if (kind == 'wood' || kind == 'grass' || kind == 'wetland') {
          greens.add(CityGreen(place(f), wooded: kind == 'wood'));
        }
      }
      for (final f in areas('landuse')) {
        if (const {'cemetery', 'playground', 'pitch'}.contains(
          f.tags['class'],
        )) {
          greens.add(CityGreen(place(f), wooded: false));
        }
      }
      for (final f in areas('water')) {
        if (f.tags['brunnel'] != 'tunnel') waters.add(place(f));
      }
      for (final f in areas('building')) {
        if (f.tags['hide_3d'] == true) continue;
        final height = f.tags['render_height'];
        // 5 stands for "not known" in this schema.
        buildings.add(
          CityBuilding(
            place(f),
            height is num && (height - 5).abs() > 0.01
                ? height.toDouble()
                : null,
          ),
        );
      }
      for (final f in layers['transportation'] ?? const <TileFeature>[]) {
        final width = _width[f.tags['class']];
        if (f.shape != TileShape.line || width == null) continue;
        if (f.tags['brunnel'] == 'tunnel') continue;
        for (final line in place(f)) {
          roads.add(CityRoad(line, width));
        }
      }
    }
    return CityMap(
      greens: greens,
      waters: waters,
      roads: roads,
      buildings: buildings,
    );
  }

  static const _width = <String, double>{
    'motorway': 14,
    'trunk': 11,
    'primary': 9,
    'secondary': 9,
    'tertiary': 7.7,
    'minor': 7,
    'busway': 6,
    'service': 4.4,
    'track': 3,
    'path': 2.8,
  };

  final List<CityGreen> greens;
  final List<List<Float32List>> waters;
  final List<CityRoad> roads;
  final List<CityBuilding> buildings;
}
