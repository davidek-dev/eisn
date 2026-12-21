import 'dart:io';

import 'package:eisn/features/exercises/data/exercise_catalog_loader.dart';
import 'package:eisn/features/exercises/data/exercise_catalog_provider.dart';
import 'package:eisn/features/exercises/domain/exercise.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// The real seed library, read from the asset file.
final ExerciseCatalog testCatalog = decodeExerciseCatalog(
  File(exerciseCatalogAsset).readAsStringSync(),
);

/// Overrides the catalog provider with [testCatalog].
final Override testCatalogOverride = exerciseCatalogProvider.overrideWith(
  (ref) => testCatalog,
);
