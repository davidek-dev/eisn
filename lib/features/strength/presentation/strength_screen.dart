import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/data/morning_routine_repository.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/domain/exercise_dose.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/presentation/exercise_labels.dart';
import '../../plan/presentation/week_view_model.dart';
import '../../run/domain/run_format.dart';
import '../domain/strength_groups.dart';

part 'strength_screen.g.dart';

/// Seconds per group in the last four weeks.
@riverpod
Future<Map<StrengthGroup, int>> strengthGroups(Ref ref) async {
  final now = ref.watch(nowProvider.select(startOfDay));
  // Every stored change of a day refreshes the week, and with it this.
  ref.watch(weekViewModelProvider(0));
  final today = PlanDate.fromLocal(now);
  final checked = await ref
      .watch(morningRoutineRepositoryProvider)
      .checkedBetween(
        today.addDays(-27).toLocalDateTime(),
        today.addDays(1).toLocalDateTime(),
      );
  return groupSeconds(
    checked,
    week1Monday: ref.watch(planSettingsProvider).week1Monday,
  );
}

/// The strength section: four fans, one per group, longer means more
/// minutes in four weeks, and how the exercises of a group grow.
class StrengthScreen extends ConsumerStatefulWidget {
  const StrengthScreen({
    super.key,
    required this.onRoutine,
    required this.onStrength,
    required this.onLibrary,
    required this.onExercise,
  });

  final VoidCallback onRoutine;
  final VoidCallback onStrength;
  final VoidCallback onLibrary;
  final ValueChanged<Exercise> onExercise;

  @override
  ConsumerState<StrengthScreen> createState() => _StrengthScreenState();
}

class _StrengthScreenState extends ConsumerState<StrengthScreen> {
  StrengthGroup _group = StrengthGroup.core;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final seconds = ref.watch(strengthGroupsProvider).value ?? const {};
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final most = math.max(60, seconds.values.fold(0, math.max));
    final colors = [
      ink.calm,
      ink.calmPale,
      ink.secondary,
      Color.lerp(ink.calm, EisnNight.text, 0.35)!,
    ];
    final minutes = ((seconds[_group] ?? 0) / 60).round();
    final rows = groupProgress(
      _group,
      today,
      week1Monday: ref.watch(
        planSettingsProvider.select((s) => s.week1Monday),
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        nightGutter,
        Space.m,
        nightGutter,
        MediaQuery.paddingOf(context).bottom + Space.l,
      ),
      children: [
        NightHead(title: l10n.sectionStrength),
        const SizedBox(height: Space.m),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: DotPicture(
              size: const Size.square(330),
              label: l10n.strengthPicture,
              dots: [
                for (final g in StrengthGroup.values)
                  for (var i = 0; i < 11; i++)
                    if ((g.index * 90 + 4 + i * 8.2 - 90) * math.pi / 180
                        case final a)
                      for (
                        var k = 0;
                        k <
                            math.max(
                              1,
                              ((seconds[g] ?? 0) /
                                      most *
                                      9 *
                                      (1 - (i - 5).abs() / 9))
                                  .round(),
                            );
                        k++
                      )
                        Dot(
                          165 + math.cos(a) * (78 + k * 9.6),
                          165 + math.sin(a) * (78 + k * 9.6),
                          2 + k * 0.28,
                          g == _group ? colors[g.index] : ink.calmGround,
                        ),
              ],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$minutes',
                    textScaler: TextScaler.noScaling,
                    style: EisnType.dots(58),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    l10n.strengthMinutesOf(l10n.strengthGroup(_group.name)),
                    textScaler: TextScaler.noScaling,
                    style: EisnType.plain(EisnType.body),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            for (final g in StrengthGroup.values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: g == _group,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _group = g),
                    child: SizedBox(
                      height: Sizes.tapTarget,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 4.5,
                              backgroundColor: colors[g.index],
                            ),
                            const SizedBox(width: 7),
                            Text(
                              l10n.strengthGroup(g.name),
                              style: EisnType.plain(
                                EisnType.body,
                                color: g == _group
                                    ? EisnNight.text
                                    : EisnNight.quiet,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (final (:dose, :amounts) in rows)
          Semantics(
            button: true,
            child: InkWell(
              onTap: () => widget.onExercise(dose.exercise),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        l10n.exerciseName(dose.exercise),
                        style: EisnType.plain(EisnType.body),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: 34,
                        child: CustomPaint(
                          painter: _GrowthPainter(
                            amounts,
                            colors[_group.index],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 64,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          dose.reps == null
                              ? formatRunClock(
                                  Duration(seconds: dose.holdSeconds ?? 0),
                                )
                              : '${dose.reps}',
                          style: EisnType.dots(EisnType.row),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: Space.l),
        NightButton(
          label: l10n.homeRoutine,
          icon: EisnGlyphs.play,
          color: ink.calm,
          onPressed: widget.onRoutine,
        ),
        const SizedBox(height: Space.s),
        NightLink(text: l10n.guidedTitleStrength, onTap: widget.onStrength),
        NightLink(text: l10n.strengthLibrary, onTap: widget.onLibrary),
      ],
    );
  }
}

class _GrowthPainter extends CustomPainter {
  const _GrowthPainter(this.amounts, this.color);

  final List<int> amounts;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final low = amounts.reduce(math.min);
    final high = math.max(amounts.reduce(math.max), low + 1);
    final points = [
      for (final (i, v) in amounts.indexed)
        Offset(
          6 + i * (size.width - 18) / (amounts.length - 1),
          size.height - 6 - (v - low) / (high - low) * (size.height - 13),
        ),
    ];
    canvas
      ..drawPath(
        softLine(points),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = color,
      )
      ..drawCircle(points.last, 5, Paint()..color = EisnNight.text);
  }

  @override
  bool shouldRepaint(_GrowthPainter old) =>
      old.amounts != amounts || old.color != color;
}
