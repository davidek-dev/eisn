import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../cues/domain/cue.dart';
import '../../cues/presentation/cue_settings_view_model.dart';
import '../data/goals_provider.dart';
import '../domain/goal.dart';
import '../domain/goal_facts.dart';
import 'goal_view.dart';

/// All goals: the next one on top, then one tile per ladder and the ones
/// that happen only once. Tapping a tile opens its metals.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final all = ref.watch(goalsProvider);
    final goals = all.value;
    final next = goals == null ? null : nextGoal(goals);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            nightGutter,
            Space.s,
            nightGutter,
            Space.xl,
          ),
          children: [
            NightHead(
              title: l10n.goalsTitle,
              actions: [
                EisnIconButton(
                  icon: EisnGlyphs.close,
                  label: l10n.commonBack,
                  color: EisnNight.quiet,
                  onPressed: onBack,
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            if (goals == null)
              all.hasError
                  ? Text(
                      l10n.goalsError,
                      style: EisnType.plain(EisnType.body),
                    )
                  : const Padding(
                      padding: EdgeInsets.all(Space.xl),
                      child: Center(child: EisnDotLoader()),
                    )
            else ...[
              if (next?.next case final step?) ...[
                Text(
                  l10n.goalNext(l10n.goalStepTitle(next!.goal, step)),
                  style: EisnType.plain(EisnType.lead),
                ),
                const SizedBox(height: Space.xxs),
                Text(
                  l10n.goalProgressText(next),
                  style: EisnType.plain(
                    EisnType.small,
                    color: EisnNight.quiet,
                  ),
                ),
                const SizedBox(height: Space.l),
              ],
              _Grid(goals: [...goals.where((g) => g.goal.isLadder)]),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.l),
                child: Text(
                  l10n.goalsOnce,
                  style: EisnType.plain(
                    EisnType.body,
                    color: EisnNight.quiet,
                  ),
                ),
              ),
              _Grid(goals: [...goals.where((g) => !g.goal.isLadder)]),
            ],
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.goals});

  final List<GoalProgress> goals;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final columns = scale > 1.4 ? 2 : 3;
      final width = (box.maxWidth - (columns - 1) * Space.s) / columns;
      return Wrap(
        spacing: Space.s,
        runSpacing: 24,
        children: [
          for (final p in goals)
            SizedBox(width: width, child: _Tile(progress: p)),
        ],
      );
    },
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.progress});

  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shades = Shades.of(context);
    final p = progress;
    final reached = p.reached;
    final shown = p.goal.steps[reached == 0 ? 0 : reached - 1];
    return Semantics(
      button: true,
      label:
          '${l10n.goalName(p.goal)}, '
          '${reached == 0 ? '' : '${l10n.metalName(shown.metal)}, '}'
          '${l10n.goalProgressText(p)}',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: GoalPicture(
                goal: p.goal,
                metal: shown.metal,
                progress: reached > 0 ? 1 : p.share,
                reached: reached > 0,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              l10n.goalName(p.goal),
              textAlign: TextAlign.center,
              style: EisnType.plain(
                EisnType.small,
                color: p.goal.isLadder || reached > 0
                    ? EisnNight.text
                    : EisnNight.quiet,
              ),
            ),
            if (p.goal.isLadder) ...[
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (i, s) in p.goal.steps.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3.5),
                      child: CircleAvatar(
                        radius: i < reached
                            ? 4.4
                            : i == reached
                            ? 3.4
                            : 2.2,
                        backgroundColor: i < reached
                            ? metalColors(s.metal, shades)[2]
                            : i == reached
                            ? EisnNight.outline
                            : EisnNight.faint,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => GoalLadderScreen(progress: progress),
    ),
  );
}

void _playGoalCue(WidgetRef ref) => unawaited(
  ref.read(cueSettingsViewModelProvider.notifier).playTest(Cue.goal),
);

/// One ladder: tap a metal to look at it, also the ones still to come.
class GoalLadderScreen extends ConsumerStatefulWidget {
  const GoalLadderScreen({super.key, required this.progress});

  final GoalProgress progress;

  @override
  ConsumerState<GoalLadderScreen> createState() => _GoalLadderScreenState();
}

class _GoalLadderScreenState extends ConsumerState<GoalLadderScreen> {
  late int _at = widget.progress.reached.clamp(
    0,
    widget.progress.goal.steps.length - 1,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shades = Shades.of(context);
    final p = widget.progress;
    final step = p.goal.steps[_at];
    final top = step.metal == Metal.eisn;
    final ink = top ? shades.ground : EisnNight.text;
    return GoalMoment(
      goal: p.goal,
      step: step,
      buttonLabel: l10n.commonBack,
      onDone: () => Navigator.of(context).pop(),
      onClimb: () => _playGoalCue(ref),
      children: [
        const SizedBox(height: Space.s),
        Text(
          _at < p.reached
              ? l10n.goalDone
              : _at == p.reached
              ? l10n.goalProgressText(p)
              : l10n.goalLater,
          style: EisnType.plain(
            EisnType.small,
            color: top ? ink : EisnNight.quiet,
          ),
        ),
        if (p.goal.isLadder) ...[
          const SizedBox(height: Space.m),
          Row(
            children: [
              for (final (i, s) in p.goal.steps.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == _at,
                    label: l10n.metalName(s.metal),
                    excludeSemantics: true,
                    onTap: () => setState(() => _at = i),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _at = i);
                      },
                      child: Container(
                        height: 78,
                        decoration: BoxDecoration(
                          color: i != _at
                              ? null
                              : top
                              ? shades.onAccentNext
                              : EisnNight.raised,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < p.reached
                                    ? top
                                          ? shades.ground
                                          : metalColors(s.metal, shades)[2]
                                    : null,
                                border: i < p.reached
                                    ? null
                                    : Border.all(
                                        width: 1.8,
                                        color: top
                                            ? shades.ground
                                            : i == p.reached
                                            ? metalColors(s.metal, shades)[2]
                                            : EisnNight.faint,
                                      ),
                              ),
                              child: const SizedBox.square(dimension: 24),
                            ),
                            const SizedBox(height: Space.s),
                            FittedBox(
                              child: Text(
                                l10n.metalName(s.metal),
                                style: EisnType.plain(15, color: ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// After a run: every new goal plays once, one after the other.
class NewGoalsScreen extends ConsumerStatefulWidget {
  const NewGoalsScreen({super.key, required this.goals, required this.onDone});

  final List<NewGoal> goals;
  final VoidCallback onDone;

  @override
  ConsumerState<NewGoalsScreen> createState() => _NewGoalsScreenState();
}

class _NewGoalsScreenState extends ConsumerState<NewGoalsScreen> {
  int _at = 0;

  Future<void> _next() async {
    if (_at < widget.goals.length - 1) {
      setState(() => _at++);
      return;
    }
    final repository = ref.read(seenGoalsRepositoryProvider);
    try {
      await repository.save({
        ...await repository.load(),
        for (final (:goal, :step) in widget.goals)
          '${goal.name}.${step.metal.name}',
      });
    } on Object {
      // They would only be shown once more.
    }
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:goal, :step) = widget.goals[_at];
    final left = widget.goals.length - 1 - _at;
    return GoalMoment(
      goal: goal,
      step: step,
      buttonLabel: left == 0 ? l10n.runLiveDone : l10n.goalNextOne(left),
      onDone: _next,
      onClimb: () => _playGoalCue(ref),
    );
  }
}
