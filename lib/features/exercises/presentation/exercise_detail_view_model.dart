import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/exercise_catalog_provider.dart';
import '../domain/exercise.dart';

part 'exercise_detail_view_model.g.dart';

/// The exercise with [id], or null when the library has none, for example
/// from an outdated link.
@riverpod
Future<Exercise?> exerciseDetail(Ref ref, String id) async {
  final catalog = await ref.watch(exerciseCatalogProvider.future);
  return catalog.byId(id);
}
