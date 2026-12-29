import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/map_around.dart';
import 'map_drawing.dart';

part 'map_drawing_provider.g.dart';

/// The drawing of the map around a stored run, null without a map.
@riverpod
Future<MapDrawing?> mapDrawing(Ref ref, int runId) async {
  final around = await ref.watch(mapAroundProvider(runId).future);
  return around == null ? null : MapDrawing(around.map, around.ground);
}
