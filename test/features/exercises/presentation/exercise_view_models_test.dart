import 'package:eisn/features/exercises/domain/exercise.dart';
import 'package:eisn/features/exercises/presentation/exercise_detail_view_model.dart';
import 'package:eisn/features/exercises/presentation/exercise_list_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_catalog.dart';

void main() {
  ProviderContainer container() =>
      ProviderContainer.test(overrides: [testCatalogOverride]);

  test('the list shows every exercise until a category is selected', () async {
    final c = container();
    final state = await c.read(exerciseListViewModelProvider.future);

    expect(state.selected, isNull);
    expect(state.items, testCatalog.all);
  });

  test('selecting a category narrows the list, null shows all again', () async {
    final c = container();
    final sub = c.listen(exerciseListViewModelProvider, (_, _) {});
    addTearDown(sub.close);

    c
        .read(exerciseCategoryFilterProvider.notifier)
        .select(ExerciseCategory.core);
    final state = await c.read(exerciseListViewModelProvider.future);
    expect(state.selected, ExerciseCategory.core);
    expect(state.items, testCatalog.inCategory(ExerciseCategory.core));
    expect(state.items, isNotEmpty);

    c.read(exerciseCategoryFilterProvider.notifier).select(null);
    expect(
      (await c.read(exerciseListViewModelProvider.future)).items,
      testCatalog.all,
    );
  });

  test(
    'the detail finds an exercise by id and null for an unknown id',
    () async {
      final c = container();

      final found = await c.read(exerciseDetailProvider('plank').future);
      expect(found?.id, 'plank');
      expect(await c.read(exerciseDetailProvider('nope').future), isNull);
    },
  );
}
