import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/exercise_catalog_provider.dart';
import '../domain/exercise.dart';

part 'exercise_list_view_model.g.dart';

/// What the list screen shows: the exercises of the selected category, or
/// all of them when [selected] is null.
final class ExerciseListState {
  ExerciseListState({required this.selected, required List<Exercise> items})
    : items = List.unmodifiable(items);

  final ExerciseCategory? selected;
  final List<Exercise> items;
}

/// The category filter of the list. Null means all categories.
@riverpod
class ExerciseCategoryFilter extends _$ExerciseCategoryFilter {
  @override
  ExerciseCategory? build() => null;

  /// Shows [category] only, or everything for null.
  void select(ExerciseCategory? category) => state = category;
}

/// View model of the exercise list: the library narrowed by the filter.
@riverpod
Future<ExerciseListState> exerciseListViewModel(Ref ref) async {
  final selected = ref.watch(exerciseCategoryFilterProvider);
  final catalog = await ref.watch(exerciseCatalogProvider.future);
  return ExerciseListState(
    selected: selected,
    items: selected == null ? catalog.all : catalog.inCategory(selected),
  );
}
