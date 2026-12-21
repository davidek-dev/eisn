import '../../../l10n/app_localizations.dart';
import '../domain/exercise.dart';

/// Localized texts for the exercise library. Names, targets and cues are
/// content from the library itself and are not translated here.
extension CatalogLabels on AppLocalizations {
  String categoryName(ExerciseCategory category) => switch (category) {
    ExerciseCategory.mobility => strengthCategoryMobility,
    ExerciseCategory.core => strengthCategoryCore,
    ExerciseCategory.stability => strengthCategoryStability,
    ExerciseCategory.strength => strengthCategoryStrength,
  };

  /// Sets with repetitions or hold time, for example `2 x 12 per side`.
  String dosageText(Dosage dosage) => switch (dosage) {
    RepsDosage(:final sets, :final reps, perSide: true) => planDoseRepsPerSide(
      sets,
      reps,
    ),
    RepsDosage(:final sets, :final reps) => planDoseReps(sets, reps),
    HoldDosage(:final sets, :final seconds, perSide: true) =>
      planDoseHoldPerSide(sets, seconds),
    HoldDosage(:final sets, :final seconds) => planDoseHold(sets, seconds),
  };
}
