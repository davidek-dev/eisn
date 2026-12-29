import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import '../domain/city_map.dart';
import '../domain/clay_card.dart';
import '../domain/clay_look.dart';
import '../domain/clay_model.dart';
import '../domain/clay_picture.dart';
import '../domain/shown_route.dart';

/// One picture to take.
final class CityShot {
  const CityShot({
    required this.frame,
    required this.look,
    required this.km,
    required this.spokes,
    required this.width,
    this.fine = 1,
    this.turn = 0,
    this.rise = 1,
    this.drawn = 1,
  });

  final ShareFrame frame;
  final ClayLook look;
  final String km;
  final List<ShareSpoke> spokes;

  /// Pixels across; the height follows, see [ShareLayout].
  final int width;
  final int fine;
  final double turn;
  final double rise;
  final double drawn;

  int get height => (width * ShareLayout.height / ShareLayout.width).round();
}

/// Takes pictures of the city around one run.
abstract interface class CityStudio {
  Future<ClayImage> take(CityShot shot);
  void close();
}

/// Which tiles the pictures of [route] need.
Set<TileId> tilesOf(ShownRoute route) => {
  ...route.ground.tilesFor(ShareLayout.reachOf(ShareFrame.ring, route)),
  ...route.ground.tilesFor(
    ShareLayout.reachOf(ShareFrame.near, route),
    at: ShareLayout.nearCorner(route).offset,
  ),
};

/// Works in an isolate of its own, so the screen stays smooth. The models
/// stay there between two pictures.
class IsolateCityStudio implements CityStudio {
  IsolateCityStudio._(this._isolate, this._send, this._answers);

  static Future<IsolateCityStudio> open(
    ShownRoute route,
    Map<TileId, Uint8List> tiles,
  ) async {
    final answers = ReceivePort();
    final isolate = await Isolate.spawn(_work, (
      answers.sendPort,
      route.pieces,
      route.ground.centre,
      route.reach,
      tiles,
    ));
    final ready = Completer<SendPort>();
    final studio = Completer<IsolateCityStudio>();
    late final StreamSubscription<Object?> hearing;
    hearing = answers.listen((message) {
      if (message is SendPort) {
        ready.complete(message);
      } else if (studio.isCompleted) {
        unawaited(studio.future.then((s) => s._hear(message)));
      }
    });
    final send = await ready.future;
    studio.complete(
      IsolateCityStudio._(isolate, send, () {
        unawaited(hearing.cancel());
        answers.close();
      }),
    );
    return studio.future;
  }

  final Isolate _isolate;
  final SendPort _send;
  final void Function() _answers;
  final Map<int, Completer<ClayImage>> _waiting = {};
  int _next = 0;

  void _hear(Object? message) {
    if (message case (final int id, final ClayImage image)) {
      _waiting.remove(id)?.complete(image);
    } else if (message case (final int id, final String problem)) {
      _waiting.remove(id)?.completeError(StateError(problem));
    }
  }

  @override
  Future<ClayImage> take(CityShot shot) {
    final id = _next++;
    final waiting = _waiting[id] = Completer<ClayImage>();
    _send.send((id, shot));
    return waiting.future;
  }

  @override
  void close() {
    _isolate.kill(priority: Isolate.immediate);
    _answers();
    for (final w in _waiting.values) {
      w.completeError(StateError('closed'));
    }
    _waiting.clear();
  }

  static Future<void> _work(
    (
      SendPort,
      List<Float32List>,
      Place,
      double,
      Map<TileId, Uint8List>,
    )
    start,
  ) async {
    final (answers, pieces, centre, reach, tiles) = start;
    final asked = ReceivePort();
    answers.send(asked.sendPort);
    final route = ShownRoute(Ground(centre), pieces, reach);
    CityMap? map;
    final models = <ShareFrame, ClayModel>{};
    ClayModel modelOf(ShareFrame frame) => models[frame] ??= () {
      final near = frame == ShareFrame.near
          ? ShareLayout.nearCorner(route)
          : (offset: (0.0, 0.0), quarter: 0);
      return ClayModel.build(
        map ??= CityMap.read(tiles, route.ground),
        pieces,
        plate: frame == ShareFrame.ring ? ClayPlate.disc : ClayPlate.slab,
        reach: ShareLayout.reachOf(frame, route),
        offset: near.offset,
        quarter: near.quarter,
      );
    }();

    await for (final message in asked) {
      final (id, shot) = message as (int, CityShot);
      try {
        answers.send((
          id,
          await ClayPicture.render(
            model: modelOf(shot.frame),
            view: ShareLayout.viewOf(shot.frame, turn: shot.turn),
            look: shot.look,
            balls: ShareLayout.balls(shot.frame, shot.km, shot.spokes),
            width: shot.width,
            height: shot.height,
            fine: shot.fine,
            rise: shot.rise,
            drawn: shot.drawn,
            workers: shot.fine > 1 ? 3 : 1,
          ),
        ));
      } on Object catch (e) {
        // Only the kind of problem: the message could hold a place.
        answers.send((id, '${e.runtimeType}'));
      }
    }
  }
}
