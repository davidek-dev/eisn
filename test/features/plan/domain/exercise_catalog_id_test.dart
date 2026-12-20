import 'dart:io';

import 'package:eisn/features/exercises/data/exercise_catalog_loader.dart';
import 'package:eisn/features/plan/domain/exercise_catalog_id.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:flutter_test/flutter_test.dart';

ExerciseDose _dose(Exercise exercise, [ExerciseVariant? variant]) =>
    ExerciseDose(exercise: exercise, variant: variant, sets: 2, reps: 10);

void main() {
  final catalog = decodeExerciseCatalog(
    File(exerciseCatalogAsset).readAsStringSync(),
  );

  test('every exercise with every variant maps to a library entry', () {
    for (final exercise in Exercise.values) {
      for (final variant in [null, ...ExerciseVariant.values]) {
        final id = catalogIdOf(_dose(exercise, variant));
        expect(
          catalog.byId(id),
          isNotNull,
          reason: '$exercise / $variant -> $id',
        );
      }
    }
  });

  test('variants pick their own library entry', () {
    const expected = {
      (Exercise.catCow, null): 'cat_cow',
      (Exercise.sidePlank, ExerciseVariant.kneeling): 'side_plank_knees',
      (Exercise.sidePlank, ExerciseVariant.straight): 'side_plank',
      (Exercise.sidePlank, ExerciseVariant.straightWithHipDips):
          'side_plank_hip_dips',
      (Exercise.gluteBridge, ExerciseVariant.singleLeg):
          'single_leg_glute_bridge',
      (Exercise.gluteBridge, ExerciseVariant.bothLegs): 'glute_bridge',
      (Exercise.calfRaise, ExerciseVariant.singleLegSlowLowering):
          'single_leg_calf_raise_slow_lowering',
      (Exercise.singleLegStand, ExerciseVariant.eyesClosed):
          'single_leg_stand_eyes_closed',
      (Exercise.singleLegStand, ExerciseVariant.eyesOpenOnCushion):
          'single_leg_stand',
      (Exercise.copenhagenPlank, ExerciseVariant.shortLever):
          'copenhagen_plank_short',
      (Exercise.kneelingHipFlexorStretch, null):
          'half_kneeling_hip_flexor_stretch',
    };
    for (final MapEntry(key: (exercise, variant), value: id)
        in expected.entries) {
      expect(catalogIdOf(_dose(exercise, variant)), id);
    }
  });
}
