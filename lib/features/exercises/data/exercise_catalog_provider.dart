import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/exercise.dart';
import 'exercise_catalog_loader.dart';

part 'exercise_catalog_provider.g.dart';

/// The exercise library, read once from the asset bundle and kept for the
/// life of the app. It is part of the startup preload.
@Riverpod(keepAlive: true)
Future<ExerciseCatalog> exerciseCatalog(Ref ref) =>
    ExerciseCatalogLoader(rootBundle).load();
