import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eisn/features/city/data/city_studio.dart';
import 'package:eisn/features/city/data/map_tiles.dart';
import 'package:eisn/features/city/data/picture_share.dart';
import 'package:eisn/features/city/domain/city_map.dart';
import 'package:eisn/features/city/domain/clay_card.dart';
import 'package:eisn/features/city/domain/clay_model.dart';
import 'package:eisn/features/city/domain/clay_picture.dart';
import 'package:eisn/features/city/domain/shown_route.dart';

const _folder = 'tool/reference/clay_city/sample';

/// An invented run through Helsinki, see the README beside the tiles.
List<Place> sampleRoute() => [
  for (final p
      in jsonDecode(File('$_folder/route.json').readAsStringSync()) as List)
    (
      lat: ((p as List<Object?>)[0]! as num).toDouble(),
      lon: (p[1]! as num).toDouble(),
    ),
];

/// The tiles of the sample; empty everywhere else.
class SampleTiles implements MapTiles {
  bool fail = false;
  final List<TileId> asked = [];

  @override
  Future<Uint8List> load(TileId id) async {
    asked.add(id);
    if (fail) throw const HttpException('offline');
    final file = File('$_folder/${id.z}_${id.x}_${id.y}.pbf');
    return file.existsSync() ? file.readAsBytesSync() : Uint8List(0);
  }
}

/// Takes the pictures without an isolate.
class SampleStudio implements CityStudio {
  SampleStudio(this.route, this.tiles);

  final ShownRoute route;
  final Map<TileId, Uint8List> tiles;
  final Map<ShareFrame, ClayModel> _models = {};

  @override
  void close() {}

  @override
  Future<ClayImage> take(CityShot shot) {
    final near = shot.frame == ShareFrame.near
        ? ShareLayout.nearCorner(route)
        : (offset: (0.0, 0.0), quarter: 0);
    final model = _models[shot.frame] ??= ClayModel.build(
      CityMap.read(tiles, route.ground),
      route.pieces,
      plate: shot.frame == ShareFrame.ring ? ClayPlate.disc : ClayPlate.slab,
      reach: ShareLayout.reachOf(shot.frame, route),
      offset: near.offset,
      quarter: near.quarter,
    );
    return ClayPicture.render(
      model: model,
      view: ShareLayout.viewOf(shot.frame, turn: shot.turn),
      look: shot.look,
      balls: ShareLayout.balls(shot.frame, shot.km, shot.spokes),
      width: shot.width,
      height: shot.height,
      rise: shot.rise,
      drawn: shot.drawn,
    );
  }
}

/// Answers at once with a small empty picture.
class QuickStudio implements CityStudio {
  final List<CityShot> shots = [];
  bool closed = false;

  @override
  void close() => closed = true;

  @override
  Future<ClayImage> take(CityShot shot) async {
    shots.add(shot);
    return (width: 2, height: 2, rgba: Uint8List(16));
  }
}

class FakePictureShare implements PictureShare {
  final List<Uint8List> shared = [];

  @override
  Future<void> share(Uint8List png) async => shared.add(png);
}
