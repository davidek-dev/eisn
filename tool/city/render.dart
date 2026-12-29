// Renders the sample city without Flutter, to look at the shared pictures:
//   dart run tool/city/render.dart out
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eisn/features/city/domain/city_map.dart';
import 'package:eisn/features/city/domain/clay_card.dart';
import 'package:eisn/features/city/domain/clay_look.dart';
import 'package:eisn/features/city/domain/clay_model.dart';
import 'package:eisn/features/city/domain/clay_picture.dart';
import 'package:eisn/features/city/domain/shown_route.dart';

Future<void> main(List<String> args) async {
  final out = Directory(args.first)..createSync(recursive: true);
  final sample = Directory('tool/reference/clay_city/sample');
  final route = [
    for (final p
        in jsonDecode(File('${sample.path}/route.json').readAsStringSync())
            as List)
      (lat: ((p as List)[0] as num).toDouble(), lon: (p[1] as num).toDouble()),
  ];
  final shown = ShownRoute.of(route);
  final clock = Stopwatch()..start();
  void lap(String what) {
    stdout.writeln('$what ${clock.elapsedMilliseconds} ms');
    clock.reset();
  }

  final map = CityMap.read({
    for (final f in sample.listSync().whereType<File>())
      if (f.path.endsWith('.pbf'))
        () {
          final n = f.uri.pathSegments.last.split('.').first.split('_');
          return (z: int.parse(n[0]), x: int.parse(n[1]), y: int.parse(n[2]));
        }(): f.readAsBytesSync(),
  }, shown.ground);
  lap(
    'read: ${map.buildings.length} buildings, ${map.roads.length} roads, '
    '${map.greens.length} greens, reach ${shown.reach.round()} m',
  );
  final spokes = [
    for (var i = 0; i < 39; i++)
      if (i < 5)
        const ShareSpoke.quiet()
      else if (i >= 34)
        const ShareSpoke.routine()
      else if (i < 29 && (i - 5) % 3 == 0)
        const ShareSpoke.run(5)
      else
        const ShareSpoke.walk(),
  ];
  for (final frame in ShareFrame.values) {
    final near = ShareLayout.nearCorner(shown);
    final model = ClayModel.build(
      map,
      shown.pieces,
      plate: frame == ShareFrame.ring ? ClayPlate.disc : ClayPlate.slab,
      reach: ShareLayout.reachOf(frame, shown),
      offset: frame == ShareFrame.near ? near.offset : (0, 0),
      quarter: frame == ShareFrame.near ? near.quarter : 0,
    );
    lap('model ${frame.name}');
    Future<void> shot(String name, ClayStyle style, int width, int fine,
        {double turn = 0, double rise = 1, double drawn = 1, int workers = 1}) async {
      final image = await ClayPicture.render(
        model: model,
        view: ShareLayout.viewOf(frame, turn: turn),
        look: ClayLook.of(
          style,
          accent: 0xf58e84,
          strong: 0xe05f64,
          calm: 0x5fa396,
        ),
        balls: ShareLayout.balls(frame, '5.24', spokes),
        width: width,
        height: width * 16 ~/ 9,
        fine: fine,
        rise: rise,
        drawn: drawn,
        workers: workers,
      );
      lap('$name $width x$fine');
      final body = Uint8List(image.width * image.height * 3);
      for (var i = 0, j = 0; j < body.length; i += 4, j += 3) {
        body[j] = image.rgba[i];
        body[j + 1] = image.rgba[i + 1];
        body[j + 2] = image.rgba[i + 2];
      }
      File('${out.path}/$name.ppm').writeAsBytesSync([
        ...ascii.encode('P6\n${image.width} ${image.height}\n255\n'),
        ...body,
      ]);
    }

    for (final style in ClayStyle.values) {
      await shot('${frame.name}_${style.name}', style, 1080, 2, workers: 3);
    }
    await shot('${frame.name}_quick', ClayStyle.clay, 360, 1, turn: 40);
    await shot('${frame.name}_middle', ClayStyle.clay, 720, 1);
    await shot('${frame.name}_rising', ClayStyle.clay, 360, 1, rise: 0.4, drawn: 0.5);
  }
}
