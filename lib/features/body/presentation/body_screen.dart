import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../health/data/health_history_repository.dart';
import '../../health/domain/health_history.dart';
import '../../plan/domain/plan_date.dart';
import '../data/body_height.dart';

/// Healthy ranges, see `docs/sources/body-ranges.md`.
const (double, double) healthyBmi = (18.5, 25);
const (double, double) healthyBodyFat = (8, 20);

/// Averages [values] into at most [count] groups of equal size, oldest
/// first, so a year fits into the same picture as a month.
List<double> condense(List<double> values, int count) {
  if (values.length <= count) return values;
  return [
    for (var i = 0; i < count; i++)
      if (values.sublist(
            i * values.length ~/ count,
            (i + 1) * values.length ~/ count,
          )
          case final part)
        part.reduce((a, b) => a + b) / part.length,
  ];
}

/// Weight over time, and body fat and BMI on a scale with the healthy range.
class BodyScreen extends ConsumerStatefulWidget {
  const BodyScreen({
    super.key,
    required this.onTogether,
    required this.onConnect,
  });

  final VoidCallback onTogether;
  final VoidCallback onConnect;

  @override
  ConsumerState<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends ConsumerState<BodyScreen> {
  /// Days shown, null for everything.
  int? _days = 90;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final health =
        ref.watch(healthHistoryStoreProvider).value ?? HealthHistory.empty;
    final height = ref.watch(bodyHeightProvider).value;
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    List<double> shown(List<DayValue> all) => [
      for (final v in all)
        if (_days == null || !v.day.isBefore(today.addDays(-_days!))) v.value,
    ];
    final weights = shown(health.weight);
    final fat = shown(health.bodyFat);
    final columns = condense(weights, 24);
    final low = columns.isEmpty ? 0.0 : columns.reduce(math.min);
    final high = columns.isEmpty ? 1.0 : columns.reduce(math.max);
    final span = math.max(high - low, 1.0);
    final change = weights.length < 2 ? null : weights.last - weights.first;
    double bmi(double kg) => kg / math.pow(height! / 100, 2);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        nightGutter,
        Space.m,
        nightGutter,
        MediaQuery.paddingOf(context).bottom + Space.l,
      ),
      children: [
        NightHead(title: l10n.sectionBody),
        const SizedBox(height: Space.s),
        Row(
          children: [
            for (final (days, name) in [
              (30, l10n.bodyMonth),
              (90, l10n.bodyMonths),
              (365, l10n.bodyYear),
              (null, l10n.bodyAll),
            ])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: days == _days,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _days = days),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: Sizes.tapTarget,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: days == _days ? EisnNight.raised : null,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        name,
                        style: EisnType.plain(
                          EisnType.small,
                          color: days == _days
                              ? EisnNight.text
                              : EisnNight.quiet,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        if (weights.isEmpty) ...[
          Text(l10n.bodyNothing, style: EisnType.plain(EisnType.body)),
          const SizedBox(height: Space.l),
          NightButton(
            label: l10n.sleepConnect,
            color: EisnNight.selected,
            ink: EisnNight.text,
            onPressed: widget.onConnect,
          ),
          const SizedBox(height: Space.l),
        ] else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: NightValue(
                  weights.last.toStringAsFixed(1),
                  l10n.homeKg,
                  size: EisnType.hero,
                  unitSize: 18,
                ),
              ),
              if (change != null)
                Text(
                  signed(change),
                  style: EisnType.plain(EisnType.body, color: ink.accent),
                ),
            ],
          ),
          const SizedBox(height: 14),
          DotPicture(
            size: const Size(348, 196),
            label: l10n.bodyWeightPicture(
              weights.first.toStringAsFixed(1),
              weights.last.toStringAsFixed(1),
            ),
            dots: [
              for (final (i, v) in columns.indexed)
                if (((v - low) / span * 11).round() + 1 case final top)
                  for (var k = 0; k <= top; k++)
                    Dot(
                      341 - (columns.length - 1 - i) * 14.5,
                      189 - k * 14.6,
                      k < top
                          ? 2.6
                          : i == columns.length - 1
                          ? 6.5
                          : 4.6,
                      k < top
                          ? ink.accentLow
                          : i == columns.length - 1
                          ? ink.accent
                          : EisnNight.text,
                    ),
            ],
          ),
        ],
        if (fat.isNotEmpty) ...[
          const SizedBox(height: Space.l),
          _Scale(
            name: l10n.bodyFat,
            value: fat.last,
            text: '${fat.last.toStringAsFixed(1)}%',
            change: fat.length < 2 ? null : fat.last - fat.first,
            range: healthyBodyFat,
            from: 3,
            to: 40,
          ),
        ],
        if (weights.isNotEmpty) ...[
          const SizedBox(height: Space.l),
          if (height == null)
            Text(l10n.bodyHeightWhy, style: EisnType.plain(EisnType.body))
          else
            _Scale(
              name: l10n.bodyBmi,
              value: bmi(weights.last),
              text: bmi(weights.last).toStringAsFixed(1),
              change: change == null
                  ? null
                  : bmi(weights.last) - bmi(weights.first),
              range: healthyBmi,
              from: 14,
              to: 36,
            ),
          NightLink(
            text: height == null
                ? l10n.bodyHeightAdd
                : l10n.bodyHeightValue(height),
            onTap: () => _askHeight(context, height ?? 175),
          ),
        ],
        NightLink(text: l10n.bodyTogether, onTap: widget.onTogether),
      ],
    );
  }

  Future<void> _askHeight(BuildContext context, int current) async {
    final l10n = AppLocalizations.of(context);
    var value = current;
    final chosen = await showEisnBottomSheet<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.bodyHeightValue(value),
              style: EisnType.thin(EisnType.title),
            ),
            const SizedBox(height: Space.m),
            EisnStepper(
              label: l10n.bodyHeight,
              value: value,
              min: 120,
              max: 220,
              onChanged: (v) => setState(() => value = v),
            ),
            const SizedBox(height: Space.l),
            NightButton(
              label: l10n.commonSave,
              onPressed: () => Navigator.of(context).pop(value),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await ref.read(bodyHeightProvider.notifier).save(chosen);
    }
  }
}

/// A change with its sign, such as "-3.1" with a real minus.
String signed(double change) {
  final text = change.abs().toStringAsFixed(1);
  return change < 0 ? '\u2212$text' : '+$text';
}

/// A value on a line of dots; the healthy range is drawn bigger.
class _Scale extends StatelessWidget {
  const _Scale({
    required this.name,
    required this.value,
    required this.text,
    required this.change,
    required this.range,
    required this.from,
    required this.to,
  });

  final String name;
  final double value;
  final String text;
  final double? change;
  final (double, double) range;
  final double from;
  final double to;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    double x(double v) => 8 + (v.clamp(from, to) - from) / (to - from) * 332;
    String plain(double v) =>
        v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(name, style: EisnType.plain(EisnType.body))),
            if (change case final change?) ...[
              Text(
                signed(change),
                style: EisnType.plain(EisnType.small, color: ink.accent),
              ),
              const SizedBox(width: 12),
            ],
            Text(text, style: EisnType.dots(EisnType.value)),
          ],
        ),
        const SizedBox(height: Space.s),
        DotPicture(
          size: const Size(348, 32),
          label: l10n.bodyScalePicture(
            name,
            text,
            plain(range.$1),
            plain(range.$2),
          ),
          dots: [
            for (var i = 0; i < 38; i++)
              if (from + (to - from) * i / 37 case final v)
                Dot(
                  x(v),
                  16,
                  v >= range.$1 && v <= range.$2 ? 3 : 1.5,
                  v >= range.$1 && v <= range.$2
                      ? ink.calm
                      : EisnNight.missed,
                ),
            Dot(x(value), 16, 12, ink.ground),
            Dot(x(value), 16, 8, ink.accent),
          ],
        ),
        ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, box) => SizedBox(
              height: 22,
              child: Stack(
                children: [
                  for (final v in [range.$1, range.$2])
                    Positioned(
                      left: x(v) / 348 * box.maxWidth - 24,
                      width: 48,
                      child: Text(
                        plain(v),
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: EisnType.plain(15, color: EisnNight.quiet),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
