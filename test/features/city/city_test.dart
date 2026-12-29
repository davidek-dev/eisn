import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:eisn/features/city/data/city_studio.dart';
import 'package:eisn/features/city/data/map_tiles.dart';
import 'package:eisn/features/city/domain/city_map.dart';
import 'package:eisn/features/city/domain/clay_card.dart';
import 'package:eisn/features/city/domain/clay_look.dart';
import 'package:eisn/features/city/domain/clay_model.dart';
import 'package:eisn/features/city/domain/clay_picture.dart';
import 'package:eisn/features/city/domain/shown_route.dart';
import 'package:eisn/features/city/domain/vector_tile.dart';
import 'package:flutter_test/flutter_test.dart';

import 'city_sample.dart';

void main() {
  final route = sampleRoute();
  final shown = ShownRoute.of(route);

  Future<CityMap> readMap() async {
    final source = SampleTiles();
    return CityMap.read({
      for (final id in tilesOf(shown)) id: await source.load(id),
    }, shown.ground);
  }

  group('map', () {
    test('reads buildings, water, parks and streets of the sample', () async {
      final map = await readMap();
      expect(map.buildings.length, greaterThan(500));
      expect(map.roads.length, greaterThan(1000));
      expect(map.greens, isNotEmpty);
      expect(map.waters, isNotEmpty);
      // Heights: some known, and "5" means not known.
      expect(map.buildings.where((b) => b.height != null), isNotEmpty);
      expect(map.buildings.where((b) => b.height == null), isNotEmpty);
    });

    test('broken data is refused, not half read', () {
      expect(
        () => readVectorTile(Uint8List.fromList([0x1a, 0x7f, 1]), {'water'}),
        throwsFormatException,
      );
      expect(readVectorTile(Uint8List(0), {'water'}), isEmpty);
    });

    test('metres and places fit together', () {
      final ground = Ground((lat: 53.5, lon: 10));
      final there = ground.placeAt(1000, -500);
      final (x, y) = ground.meters(there);
      expect(x, closeTo(1000, 0.01));
      expect(y, closeTo(-500, 0.01));
      // One degree of latitude is about 111 km.
      expect((there.lat - 53.5) * 111200, closeTo(500, 5));
    });

    test('never asks for more than 36 tiles', () {
      for (final reach in [300.0, 1500.0, 3000.0, 6000.0, 12000.0]) {
        final ids = Ground((lat: 53.5, lon: 10)).tilesFor(reach);
        expect(ids.length, inInclusiveRange(1, 36), reason: '$reach m');
      }
    });
  });

  group('shown route', () {
    test('nothing near the start and the finish is shown', () {
      for (final end in [route.first, route.last]) {
        final (x, y) = shown.ground.meters(end);
        var nearest = double.infinity;
        for (final piece in shown.pieces) {
          for (var i = 0; i + 1 < piece.length; i += 2) {
            nearest = math.min(
              nearest,
              math.sqrt(math.pow(piece[i] - x, 2) + math.pow(piece[i + 1] - y, 2)),
            );
          }
        }
        // The circle of 200 m is shifted by at most 120 m.
        expect(nearest, greaterThan(75));
      }
    });

    test('the hidden circle is the same for every run from one place', () {
      final again = ShownRoute.of([
        for (final p in route) (lat: p.lat + 1e-7, lon: p.lon + 1e-7),
      ]);
      expect(again.pieces.length, shown.pieces.length);
      expect(again.reach, closeTo(shown.reach, 1));
    });

    test('an empty or tiny run gives nothing to show', () {
      expect(ShownRoute.of(const []).pieces, isEmpty);
      expect(ShownRoute.of([route.first]).pieces, isEmpty);
      expect(ShownRoute.of([route.first, route.first]).pieces, isEmpty);
    });
  });

  test('a picture has a city, the route and the ground', () async {
    final model = ClayModel.build(
      await readMap(),
      shown.pieces,
      plate: ClayPlate.disc,
      reach: ShareLayout.reachOf(ShareFrame.ring, shown),
    );
    for (final kind in [
      Clay.ground,
      Clay.road,
      Clay.green,
      Clay.water,
      Clay.building,
      Clay.tree,
      Clay.route,
      Clay.outside,
    ]) {
      expect(model.material, contains(kind), reason: 'material $kind');
    }
    final look = ClayLook.of(
      ClayStyle.clay,
      accent: 0xf58e84,
      strong: 0xe05f64,
      calm: 0x5fa396,
    );
    final image = await ClayPicture.render(
      model: model,
      view: ShareLayout.viewOf(ShareFrame.ring),
      look: look,
      balls: ShareLayout.balls(ShareFrame.ring, '12.34', const [
        ShareSpoke.run(5),
        ShareSpoke.walk(),
      ]),
      width: 180,
      height: 320,
    );
    expect(image.rgba.length, 180 * 320 * 4);
    // The corner is bare ground, in its own colour.
    expect(image.rgba[0], closeTo((look.ground >> 16) & 0xff, 3));
    var red = 0;
    for (var i = 0; i < image.rgba.length; i += 4) {
      if (image.rgba[i] > 150 && image.rgba[i + 1] < 120) red++;
    }
    expect(red, greaterThan(100));
  });

  test('a long distance still fits on the picture', () {
    for (final km in ['0.80', '9.99', '42.20', '100.00']) {
      expect(
        ShareLayout.digitsOf(km).end,
        lessThanOrEqualTo(ShareLayout.width - 440),
        reason: km,
      );
    }
  });

  test('a tile from the cache needs no internet', () async {
    final folder = Directory.systemTemp.createTempSync('eisn_tiles');
    addTearDown(() => folder.deleteSync(recursive: true));
    File('${folder.path}/14_1_2.pbf').writeAsBytesSync([1, 2, 3]);
    final tiles = OpenFreeMapTiles(cache: folder);
    expect(await tiles.load((z: 14, x: 1, y: 2)), [1, 2, 3]);
  });
}
