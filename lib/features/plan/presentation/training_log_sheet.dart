import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/training_log.dart';
import 'log_input.dart';

/// Opens the log sheet after a session and returns what the user saved, or
/// null when the sheet was dismissed. [initial] fills the fields when a log
/// is edited.
Future<TrainingLog?> showTrainingLogSheet({
  required BuildContext context,
  required TrainingLog initial,
}) {
  return showEisnBottomSheet<TrainingLog>(
    context: context,
    builder: (context) => TrainingLogForm(
      initial: initial,
      onSave: (log) => Navigator.of(context).pop(log),
    ),
  );
}

/// The form inside the log sheet: done or skipped, feel, sleep, pain, a
/// note and a manual distance and duration.
class TrainingLogForm extends StatefulWidget {
  const TrainingLogForm({
    required this.initial,
    required this.onSave,
    super.key,
  });

  final TrainingLog initial;
  final ValueChanged<TrainingLog> onSave;

  @override
  State<TrainingLogForm> createState() => _TrainingLogFormState();
}

class _TrainingLogFormState extends State<TrainingLogForm> {
  late LogOutcome _outcome = widget.initial.outcome;
  late int? _feel = widget.initial.feel;
  late PainLevel? _pain = widget.initial.pain;
  late final _sleep = TextEditingController(
    text: _formatDecimal(widget.initial.sleepHours),
  );
  late final _distance = TextEditingController(
    text: _formatDecimal(
      widget.initial.distanceMeters == null
          ? null
          : widget.initial.distanceMeters! / _metersPerKm,
    ),
  );
  late final _duration = TextEditingController(
    text: widget.initial.durationMinutes?.toString() ?? '',
  );
  late final _note = TextEditingController(text: widget.initial.note ?? '');

  static const _metersPerKm = 1000;

  @override
  void dispose() {
    _sleep.dispose();
    _distance.dispose();
    _duration.dispose();
    _note.dispose();
    super.dispose();
  }

  /// "7.5", or "4.2" for 4200 m; whole numbers without a decimal point.
  static String _formatDecimal(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toString();
  }

  bool get _done => _outcome == LogOutcome.done;

  ParsedNumber get _sleepParsed {
    final parsed = parseOptionalDecimal(_sleep.text);
    final v = parsed.value;
    final inRange = v == null || (v >= 0 && v <= TrainingLog.sleepHoursMax);
    return (value: parsed.value, isValid: parsed.isValid && inRange);
  }

  ParsedNumber get _distanceParsed {
    final parsed = parseOptionalDecimal(_distance.text);
    final v = parsed.value;
    final inRange =
        v == null ||
        (v >= 0 && v * _metersPerKm <= TrainingLog.distanceMetersMax);
    return (value: v, isValid: parsed.isValid && inRange);
  }

  ({int? value, bool isValid}) get _durationParsed {
    final parsed = parseOptionalInt(_duration.text);
    final v = parsed.value;
    final inRange =
        v == null || (v >= 0 && v <= TrainingLog.durationMinutesMax);
    return (value: v, isValid: parsed.isValid && inRange);
  }

  bool get _noteValid => _note.text.trim().length <= TrainingLog.noteMaxLength;

  bool get _valid =>
      _sleepParsed.isValid &&
      _noteValid &&
      (!_done || (_distanceParsed.isValid && _durationParsed.isValid));

  void _save() {
    if (!_valid) return;
    final note = _note.text.trim();
    final distanceKm = _done ? _distanceParsed.value : null;
    widget.onSave(
      TrainingLog(
        outcome: _outcome,
        feel: _feel,
        sleepHours: _sleepParsed.value,
        pain: _pain,
        note: note.isEmpty ? null : note,
        distanceMeters: distanceKm == null
            ? null
            : (distanceKm * _metersPerKm).round(),
        durationMinutes: _done ? _durationParsed.value : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final invalid = l10n.planLogInvalidNumber;
    const decimalKeyboard = TextInputType.numberWithOptions(decimal: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.planLogTitle, style: text.titleLarge),
        ),
        const SizedBox(height: Space.l),
        EisnSegmentedControl<LogOutcome>(
          segments: [
            EisnSegment(value: LogOutcome.done, label: l10n.planLogOutcomeDone),
            EisnSegment(
              value: LogOutcome.skipped,
              label: l10n.planLogOutcomeSkipped,
            ),
          ],
          selected: _outcome,
          onChanged: (outcome) => setState(() => _outcome = outcome),
        ),
        const SizedBox(height: Space.l),
        Row(
          children: [
            Text(l10n.planLogFeelLabel, style: text.titleMedium),
            const Spacer(),
            Text(
              _feel == null
                  ? l10n.planLogFeelUnset
                  : l10n.planLogFeelValue(_feel!),
              style: text.bodyMedium,
            ),
            if (_feel != null) ...[
              const SizedBox(width: Space.s),
              EisnButton(
                label: l10n.planLogFeelClear,
                variant: EisnButtonVariant.text,
                size: EisnButtonSize.small,
                onPressed: () => setState(() => _feel = null),
              ),
            ],
          ],
        ),
        // Unset reads as a slider at rest: the thumb sits at the start and
        // the text above says "not set" until the user picks a value.
        EisnSlider(
          value: (_feel ?? TrainingLog.feelMin).toDouble(),
          min: TrainingLog.feelMin.toDouble(),
          max: TrainingLog.feelMax.toDouble(),
          divisions: TrainingLog.feelMax - TrainingLog.feelMin,
          label: _feel == null ? null : l10n.planLogFeelValue(_feel!),
          semanticLabel: l10n.planLogFeelLabel,
          semanticFormatter: (v) => l10n.planLogFeelValue(v.round()),
          onChanged: (v) => setState(() => _feel = v.round()),
        ),
        const SizedBox(height: Space.m),
        Text(l10n.planLogPainLabel, style: text.titleMedium),
        _PainChoice(
          level: _pain,
          onChanged: (level) => setState(() => _pain = level),
        ),
        if (_pain?.meansStop ?? false)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Semantics(
              liveRegion: true,
              child: Text(l10n.planLogPainStopHint, style: text.bodyMedium),
            ),
          ),
        const SizedBox(height: Space.l),
        EisnTextField(
          label: l10n.planLogSleepLabel,
          controller: _sleep,
          keyboardType: decimalKeyboard,
          error: _sleepParsed.isValid ? null : invalid,
          onChanged: (_) => setState(() {}),
        ),
        if (_done) ...[
          const SizedBox(height: Space.m),
          EisnTextField(
            label: l10n.planLogDistanceLabel,
            controller: _distance,
            keyboardType: decimalKeyboard,
            error: _distanceParsed.isValid ? null : invalid,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Space.m),
          EisnTextField(
            label: l10n.planLogDurationLabel,
            controller: _duration,
            keyboardType: TextInputType.number,
            error: _durationParsed.isValid ? null : invalid,
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: Space.m),
        EisnTextField(
          label: l10n.planLogNoteLabel,
          controller: _note,
          keyboardType: TextInputType.multiline,
          maxLines: 3,
          error: _noteValid
              ? null
              : l10n.planLogNoteTooLong(TrainingLog.noteMaxLength),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.l),
        EisnButton(label: l10n.planLogSave, onPressed: _valid ? _save : null),
      ],
    );
  }
}

/// The three pain levels as a radio group. Each option has the traffic light
/// dot and names the level and what it means, so colour is never the only
/// signal.
class _PainChoice extends StatelessWidget {
  const _PainChoice({required this.level, required this.onChanged});

  final PainLevel? level;
  final ValueChanged<PainLevel> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget dot(EisnSignalLevel signal) => EisnPainDot(level: signal);
    return Column(
      children: [
        EisnRadio<PainLevel>(
          value: PainLevel.green,
          groupValue: level,
          onChanged: onChanged,
          label: l10n.commonPainGreen,
          leading: dot(EisnSignalLevel.green),
        ),
        EisnRadio<PainLevel>(
          value: PainLevel.amber,
          groupValue: level,
          onChanged: onChanged,
          label: l10n.commonPainWithLabel(
            l10n.commonPainAmber,
            l10n.planLogPainAmberDetail,
          ),
          leading: dot(EisnSignalLevel.amber),
        ),
        EisnRadio<PainLevel>(
          value: PainLevel.red,
          groupValue: level,
          onChanged: onChanged,
          label: l10n.commonPainWithLabel(
            l10n.commonPainRed,
            l10n.planLogPainRedDetail,
          ),
          leading: dot(EisnSignalLevel.red),
        ),
      ],
    );
  }
}
