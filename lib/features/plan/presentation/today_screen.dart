import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/exercise_routes.dart';
import '../domain/day_plan.dart';
import '../domain/exercise_catalog_id.dart';
import '../domain/exercise_dose.dart';
import '../domain/morning_routine.dart';
import '../domain/run_walk_plan.dart';
import 'exercise_labels.dart';
import 'today_view_model.dart';

/// First screen of the app: today's run with exact intervals, the morning
/// routine as a checklist, or the rest day.
///
/// Scrolls, and pads its end by the height of the floating navigation bar
/// (reported by the scaffold as bottom padding) so the last row is never
/// hidden under the glass. [footer] is shown after the content;
/// [headerAction] sits at the end of the header line, beside the wordmark.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({
    super.key,
    this.footer,
    this.headerAction,
    this.onOpenWeek,
  });

  final Widget? footer;
  final Widget? headerAction;

  /// Opens the week view. The entry point is hidden when null.
  final VoidCallback? onOpenWeek;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app may come back on a later day than it was left.
    _lifecycle = AppLifecycleListener(
      onResume: () =>
          ref.read(todayViewModelProvider.notifier).checkForNewDay(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayViewModelProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Space.l,
        Space.l,
        Space.l,
        Space.l + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Row(children: [const Wordmark(), const Spacer(), ?widget.headerAction]),
        const SizedBox(height: Space.xxl),
        Text(l10n.todayTitle, style: text.headlineMedium),
        // A reload keeps the previous content on screen, so the list never
        // blanks. Only the first load shows placeholders.
        AnimatedSwitcher(
          duration: Motion.of(context, Motion.base),
          switchInCurve: Motion.enter,
          switchOutCurve: Motion.exit,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topLeft,
            children: [...previous, ?current],
          ),
          child: switch (today) {
            // A failed reload shows the error rather than stale content.
            AsyncError() || AsyncValue(value: null, hasError: true) => _Message(
              key: const ValueKey('error'),
              text: l10n.planLoadError,
            ),
            AsyncValue(:final value?) => _TodayContent(
              key: const ValueKey('content'),
              state: value,
              onOpenWeek: widget.onOpenWeek,
            ),
            _ => const _TodaySkeleton(key: ValueKey('loading')),
          },
        ),
        ?widget.footer,
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

/// Placeholder shapes of the content while the first load runs.
class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.planLoading,
      child: const Padding(
        padding: EdgeInsets.only(top: Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EisnSkeleton(width: Space.xxxl + Space.xl),
            SizedBox(height: Space.xl),
            EisnSkeleton(height: Space.xxl),
            SizedBox(height: Space.m),
            EisnSkeleton(height: Space.xxl),
            SizedBox(height: Space.m),
            EisnSkeleton(height: Space.xxl),
          ],
        ),
      ),
    );
  }
}

class _TodayContent extends ConsumerWidget {
  const _TodayContent({required this.state, this.onOpenWeek, super.key});

  final TodayState state;
  final VoidCallback? onOpenWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final plan = state.plan;
    final model = ref.read(todayViewModelProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Space.xs),
        Text(
          DateFormat.MMMMEEEEd().format(state.date).toLowerCase(),
          style: text.bodyMedium,
        ),
        if (onOpenWeek case final onOpenWeek?)
          Align(
            alignment: Alignment.centerLeft,
            child: EisnButton(
              label: l10n.planWeekOpen,
              variant: EisnButtonVariant.text,
              size: EisnButtonSize.small,
              onPressed: onOpenWeek,
            ),
          ),
        const SizedBox(height: Space.l),
        if (plan.isRestDay)
          EisnCard(
            padding: const EdgeInsets.all(Space.s),
            child: EisnSessionRow(
              title: l10n.restDay,
              subtitle: l10n.planRestDayBody,
              state: EisnSessionState.rest,
              onChanged: null,
            ),
          ),
        if (plan.phase == PlanPhase.beforeStart)
          _Message(text: l10n.planNotStartedTitle),
        if (plan.phase == PlanPhase.ended) _Message(text: l10n.planEndedTitle),
        if (plan.runWalk case final run?) ...[
          EisnSectionHeader(title: l10n.planSectionRun),
          _RunCard(
            run: run,
            done: state.isRunDone,
            onChanged: (done) => model.setRunDone(done: done),
          ),
        ],
        if (plan.morningRoutine case final routine?) ...[
          const SizedBox(height: Space.l),
          _RoutineSection(
            routine: routine,
            checked: state.checkedExercises,
            onChanged: (exercise, checked) =>
                model.setExerciseChecked(exercise, checked: checked),
          ),
        ],
        for (final session in state.otherSessions) ...[
          const SizedBox(height: Space.l),
          EisnSessionRow(
            title: session.title,
            subtitle: session.plannedMinutes == null
                ? null
                : l10n.planSessionMinutes(session.plannedMinutes!),
            checked: session.isCompleted,
            onChanged: (done) => model.setSessionDone(session.id, done: done),
          ),
        ],
      ],
    );
  }
}

/// The run of the day: one row to log it, and the steps in order.
class _RunCard extends StatelessWidget {
  const _RunCard({
    required this.run,
    required this.done,
    required this.onChanged,
  });

  final RunWalkSession run;
  final bool done;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final interval = run.interval;
    // The steps line up with the title of the row, right of the checkbox.
    const indent = EdgeInsets.only(
      left: Space.s + Sizes.checkbox + Space.m,
      right: Space.s,
      bottom: Space.xs,
    );

    Widget step(String text, {TextStyle? style}) => Padding(
      padding: indent,
      child: Text(text, style: style ?? theme.textTheme.bodyMedium),
    );

    return EisnCard(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnSessionRow(
            title: switch (run.kind) {
              RunWalkKind.main => l10n.planRunMain,
              RunWalkKind.easy => l10n.planRunEasy,
            },
            subtitle: l10n.planRunSubtitle(run.totalMinutes),
            checked: done,
            onChanged: onChanged,
          ),
          const SizedBox(height: Space.xs),
          step(l10n.planStepWarmUp(run.warmUpWalkMinutes)),
          step(
            l10n.planRunIntervals(
              interval.repeats,
              interval.runSeconds,
              interval.walkSeconds,
            ),
            style: theme.textTheme.titleMedium,
          ),
          step(l10n.planStepCoolDown(run.coolDownWalkMinutes)),
          step(switch (run.followUp) {
            FollowUpKind.stretching => l10n.planStepStretching(
              run.followUpMinutes,
            ),
            FollowUpKind.runnerStrength => l10n.planStepRunnerStrength(
              run.followUpMinutes,
            ),
          }),
          for (final dose in run.followUpExercises)
            Padding(
              padding: indent.copyWith(left: indent.left + Space.m),
              child: _ExerciseLink(
                dose: dose,
                child: Text(
                  l10n.planExerciseDose(
                    l10n.exerciseTitle(dose),
                    l10n.doseText(dose),
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          const SizedBox(height: Space.xs),
          step(l10n.planRunHint, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

/// The morning routine as a checklist, one row per exercise.
class _RoutineSection extends StatelessWidget {
  const _RoutineSection({
    required this.routine,
    required this.checked,
    required this.onChanged,
  });

  final MorningRoutine routine;
  final Set<Exercise> checked;
  final void Function(Exercise exercise, bool checked) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EisnSectionHeader(title: l10n.planSectionMorningRoutine),
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Text(
            [
              l10n.planMorningRoutineSubtitle(routine.totalMinutes),
              if (routine.isReduced) l10n.planMorningRoutineReduced,
            ].join(' / '),
            style: text.bodyMedium,
          ),
        ),
        EisnCard(
          padding: const EdgeInsets.symmetric(vertical: Space.s),
          child: Column(
            children: [
              for (final dose in routine.exercises)
                EisnSessionRow(
                  title: l10n.exerciseTitle(dose),
                  subtitle: l10n.doseText(dose),
                  checked: checked.contains(dose.exercise),
                  onChanged: (value) => onChanged(dose.exercise, value),
                  trailing: EisnIconButton(
                    icon: EisnGlyphs.info,
                    label: l10n.strengthOpenExercise(l10n.exerciseTitle(dose)),
                    onPressed: () =>
                        context.push(exerciseDetailPath(catalogIdOf(dose))),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Makes a follow-up line open the exercise it names. The line itself is
/// the target, at least [Sizes.tapTarget] high.
class _ExerciseLink extends StatelessWidget {
  const _ExerciseLink({required this.dose, required this.child});

  final ExerciseDose dose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      hint: l10n.strengthOpenExercise(l10n.exerciseTitle(dose)),
      child: InkWell(
        onTap: () => context.push(exerciseDetailPath(catalogIdOf(dose))),
        borderRadius: BorderRadius.circular(Radii.s),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ),
    );
  }
}
