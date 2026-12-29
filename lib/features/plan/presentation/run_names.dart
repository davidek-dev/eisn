import '../../../l10n/app_localizations.dart';
import '../domain/run_walk_plan.dart';

extension RunNames on AppLocalizations {
  /// A run in three words, such as "8 x 1 min" or "20 min run".
  String runShortName(RunWalkSession run) {
    final i = run.interval;
    if (i.repeats == 1 || i.walkSeconds == 0) {
      return planRunContinuousShort((i.repeats * i.runSeconds / 60).round());
    }
    final minutes = i.runSeconds / 60;
    final text = minutes == minutes.roundToDouble()
        ? '${minutes.round()}'
        : minutes.toStringAsFixed(1);
    return planRunShort(i.repeats, text);
  }
}
