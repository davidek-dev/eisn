import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/exercise.dart';
import 'catalog_labels.dart';
import 'exercise_list_view_model.dart';
import 'exercise_routes.dart';

/// The exercise library: a category filter and one row per exercise. A row
/// opens the detail screen.
///
/// Scrolls, and pads its end by the height of the floating navigation bar
/// (reported by the scaffold as bottom padding).
class ExerciseListScreen extends ConsumerWidget {
  const ExerciseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(exerciseListViewModelProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        Space.l,
        Space.l,
        Space.l + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.sectionStrength,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: Space.m),
        _CategoryFilter(selected: state.value?.selected),
        const SizedBox(height: Space.m),
        switch (state) {
          // A filter change keeps the old rows until the new ones are ready.
          AsyncValue(:final value?) => _ExerciseRows(items: value.items),
          AsyncError() => Padding(
            padding: const EdgeInsets.only(top: Space.l),
            child: Text(
              l10n.strengthLoadError,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          _ => const _ListSkeleton(),
        },
      ],
    );
  }
}

class _CategoryFilter extends ConsumerWidget {
  const _CategoryFilter({required this.selected});

  final ExerciseCategory? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.read(exerciseCategoryFilterProvider.notifier);

    return Semantics(
      container: true,
      label: l10n.strengthFilterLabel,
      child: Wrap(
        spacing: Space.s,
        children: [
          EisnChip.filter(
            label: l10n.strengthFilterAll,
            selected: selected == null,
            onSelected: (_) => filter.select(null),
          ),
          for (final category in ExerciseCategory.values)
            EisnChip.filter(
              label: l10n.categoryName(category),
              selected: selected == category,
              // Tapping the selected category again shows all.
              onSelected: (on) => filter.select(on ? category : null),
            ),
        ],
      ),
    );
  }
}

class _ExerciseRows extends StatelessWidget {
  const _ExerciseRows({required this.items});

  final List<Exercise> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        for (final exercise in items)
          EisnListTile(
            title: exercise.name,
            subtitle:
                '${exercise.target} / ${l10n.dosageText(exercise.dosage)}',
            showChevron: true,
            onTap: () => context.push(exerciseDetailPath(exercise.id)),
          ),
      ],
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).strengthLoading,
      child: const Column(
        children: [
          EisnSkeleton(height: Space.xxl),
          SizedBox(height: Space.m),
          EisnSkeleton(height: Space.xxl),
          SizedBox(height: Space.m),
          EisnSkeleton(height: Space.xxl),
        ],
      ),
    );
  }
}
