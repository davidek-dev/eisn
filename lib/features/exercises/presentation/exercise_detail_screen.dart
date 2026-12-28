import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../guided/domain/guided_source.dart';
import '../../guided/presentation/guided_routes.dart';
import '../domain/exercise.dart';
import 'catalog_labels.dart';
import 'exercise_detail_view_model.dart';

/// One exercise: what it works, how to do it, its default dose and when to
/// skip it. An id the library does not know shows an empty state.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final exercise = ref.watch(exerciseDetailProvider(id));
    final top =
        MediaQuery.paddingOf(context).top +
        const EisnGlassAppBar(title: '').preferredSize.height;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: EisnGlassAppBar(
        title: exercise.value?.name ?? l10n.strengthDetailTitle,
      ),
      body: switch (exercise) {
        AsyncValue(value: final Exercise exercise) => _Content(
          exercise: exercise,
          top: top,
        ),
        AsyncValue(value: null, hasValue: true) => Padding(
          padding: EdgeInsets.only(top: top),
          child: EisnEmptyState(
            icon: EisnGlyphs.info,
            title: l10n.strengthNotFoundTitle,
            body: l10n.strengthNotFoundBody,
          ),
        ),
        AsyncError() => Padding(
          padding: EdgeInsets.only(top: top),
          child: EisnEmptyState(
            icon: EisnGlyphs.error,
            title: l10n.strengthLoadError,
          ),
        ),
        _ => Padding(
          padding: EdgeInsets.fromLTRB(Space.l, top + Space.l, Space.l, 0),
          child: Semantics(
            label: l10n.strengthLoading,
            child: const Column(
              children: [
                EisnSkeleton(height: Space.xxl),
                SizedBox(height: Space.m),
                EisnSkeleton(height: Space.xxl),
              ],
            ),
          ),
        ),
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.exercise, required this.top});

  final Exercise exercise;
  final double top;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        top + Space.l,
        Space.l,
        Space.l + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: EisnBadge(label: l10n.categoryName(exercise.category)),
        ),
        const SizedBox(height: Space.m),
        EisnSectionHeader(title: l10n.strengthTargetTitle),
        Text(exercise.target, style: text.bodyLarge),
        const SizedBox(height: Space.m),
        EisnSectionHeader(title: l10n.strengthDosageTitle),
        EisnCard(
          padding: const EdgeInsets.all(Space.m),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              l10n.dosageText(exercise.dosage),
              style: text.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: Space.m),
        Align(
          alignment: Alignment.centerLeft,
          child: EisnButton(
            label: l10n.guidedStartExercise,
            icon: EisnGlyphs.play,
            onPressed: () => context.push(
              guidedPath(GuidedSource.exercise(exercise.id)),
            ),
          ),
        ),
        if (exercise.advancedDose) ...[
          const SizedBox(height: Space.s),
          Text(l10n.strengthAdvancedDoseNote, style: text.bodyMedium),
        ],
        const SizedBox(height: Space.m),
        EisnSectionHeader(title: l10n.strengthCuesTitle),
        for (final (index, cue) in exercise.cues.indexed)
          _Cue(number: index + 1, text: cue),
        const SizedBox(height: Space.l),
        if (exercise.contraindications.isNotEmpty)
          EisnBanner(
            kind: EisnBannerKind.warning,
            title: l10n.strengthContraindicationsTitle,
            message: exercise.contraindications.join('\n'),
          ),
        if (exercise.contraindications.isNotEmpty)
          const SizedBox(height: Space.m),
        Text(l10n.strengthPainNote, style: text.bodyMedium),
      ],
    );
  }
}

class _Cue extends StatelessWidget {
  const _Cue({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: Space.l,
            child: Text('$number', style: theme.textTheme.labelSmall),
          ),
          const SizedBox(width: Space.s),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}
