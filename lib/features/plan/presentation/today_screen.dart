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
import '../../guided/domain/guided_target.dart';
import '../../guided/presentation/guided_routes.dart';
import '../domain/day_plan.dart';
import '../domain/exercise_catalog_id.dart';
import '../domain/exercise_dose.dart';
import '../domain/morning_routine.dart';
import '../domain/run_walk_plan.dart';
import '../domain/training_log.dart';
import 'exercise_labels.dart';
import 'today_view_model.dart';
import 'training_log_sheet.dart';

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
            skipped: state.isRunSkipped,
            adaptation: state.isRunSkipped ? plan.skip : null,
            log: state.runLogEntry,
            onChanged: (done) => model.setRunDone(done: done),
            onStartStrength: () =>
                context.push(guidedPath(GuidedTarget.strength)),
            onSkip: () => _saveLog(
              context,
              () => model.saveRunLog(
                const TrainingLog(outcome: LogOutcome.skipped),
              ),
            ),
            onLog: () => _logSession(
              context,
              initial:
                  state.runLogEntry ??
                  TrainingLog(
                    outcome: state.isRunSkipped
                        ? LogOutcome.skipped
                        : LogOutcome.done,
                  ),
              save: model.saveRunLog,
            ),
          ),
        ],
        if (plan.morningRoutine case final routine?) ...[
          const SizedBox(height: Space.l),
          _RoutineSection(
            routine: routine,
            checked: state.checkedExercises,
            log: state.routineSession == null
                ? null
                : state.logs[state.routineSession!.id],
            onChanged: (exercise, checked) =>
                model.setExerciseChecked(exercise, checked: checked),
            onStart: () =>
                context.push(guidedPath(GuidedTarget.morningRoutine)),
            onEditLog: () => _logSession(
              context,
              initial: state.logs[state.routineSession!.id]!,
              save: (log) =>
                  model.saveSessionLog(state.routineSession!.id, log),
            ),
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
          _LogSummary(
            log: state.logs[session.id],
            skipped:
                !session.isCompleted &&
                state.logs[session.id]?.outcome == LogOutcome.skipped,
            adaptation: null,
            canSkip: false,
            padding: const EdgeInsets.only(
              left: Space.s + Sizes.checkbox + Space.m,
            ),
            onLog: () => _logSession(
              context,
              initial:
                  state.logs[session.id] ??
                  const TrainingLog(outcome: LogOutcome.done),
              save: (log) => model.saveSessionLog(session.id, log),
            ),
            onSkip: () {},
          ),
        ],
      ],
    );
  }
}

/// Opens the log sheet and saves what comes back. Tells the user when the
/// log could not be stored.
Future<void> _logSession(
  BuildContext context, {
  required TrainingLog initial,
  required Future<bool> Function(TrainingLog log) save,
}) async {
  final log = await showTrainingLogSheet(context: context, initial: initial);
  if (log == null || !context.mounted) return;
  await _saveLog(context, () => save(log));
}

/// Runs a log write and shows a toast when it failed.
Future<void> _saveLog(
  BuildContext context,
  Future<bool> Function() write,
) async {
  final failed = AppLocalizations.of(context).planLogSaveFailed;
  final saved = await write();
  if (!saved && context.mounted) showEisnToast(context, message: failed);
}

/// The run of the day: one row to log it, and the steps in order.
class _RunCard extends StatelessWidget {
  const _RunCard({
    required this.run,
    required this.done,
    required this.skipped,
    required this.adaptation,
    required this.log,
    required this.onChanged,
    required this.onLog,
    required this.onSkip,
    required this.onStartStrength,
  });

  final RunWalkSession run;
  final bool done;
  final bool skipped;

  /// How the plan adapted after the skipped run, null when not skipped.
  final SkipAdaptation? adaptation;
  final TrainingLog? log;
  final ValueChanged<bool> onChanged;

  /// Logs the run as skipped.
  final VoidCallback onSkip;

  /// Opens the log sheet for this run.
  final VoidCallback onLog;

  /// Opens the guided mode for the strength exercises after the run.
  final VoidCallback onStartStrength;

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
            // A run without walk breaks, from the extension of the plan
            // (EIS-64), reads as minutes, not as "1 x 1800 s run / 0 s walk".
            interval.walkSeconds == 0
                ? l10n.planRunContinuous(
                    (interval.repeats * interval.runSeconds / 60).round(),
                  )
                : l10n.planRunIntervals(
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
          if (run.followUpExercises.isNotEmpty)
            Padding(
              padding: indent,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: EisnButton(
                  label: run.followUp == FollowUpKind.stretching
                      ? l10n.guidedStartStretching
                      : l10n.guidedStartStrength,
                  variant: EisnButtonVariant.text,
                  size: EisnButtonSize.small,
                  onPressed: onStartStrength,
                ),
              ),
            ),
          const SizedBox(height: Space.xs),
          step(l10n.planRunHint, style: theme.textTheme.labelSmall),
          _LogSummary(
            log: log,
            skipped: skipped,
            adaptation: adaptation,
            canSkip: !done && !skipped && log == null,
            padding: indent,
            onLog: onLog,
            onSkip: onSkip,
          ),
        ],
      ),
    );
  }
}

/// What was logged after the run, and the button that opens the log sheet.
/// The pain level always shows its words next to the dot.
class _LogSummary extends StatelessWidget {
  const _LogSummary({
    required this.log,
    required this.skipped,
    required this.adaptation,
    required this.canSkip,
    required this.padding,
    required this.onLog,
    required this.onSkip,
  });

  final TrainingLog? log;
  final bool skipped;
  final SkipAdaptation? adaptation;

  /// Whether the run can still be skipped: it is open and has no log.
  final bool canSkip;
  final EdgeInsets padding;
  final VoidCallback onLog;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final entry = log;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (skipped) Text(l10n.planLogOutcomeSkipped, style: text.bodyMedium),
          if (adaptation case final adaptation?)
            Text(switch (adaptation) {
              SkipAdaptation.repeat => l10n.planSkipRepeat,
              SkipAdaptation.carryOn => l10n.planSkipCarryOn,
            }, style: text.bodySmall),
          if (entry?.feel case final feel?)
            Text(l10n.planLogSummaryFeel(feel), style: text.bodyMedium),
          if (entry?.pain case final pain?)
            EisnPainIndicator(
              level: switch (pain) {
                PainLevel.green => EisnSignalLevel.green,
                PainLevel.amber => EisnSignalLevel.amber,
                PainLevel.red => EisnSignalLevel.red,
              },
            ),
          EisnButton(
            label: entry == null ? l10n.planLogOpen : l10n.planLogEdit,
            variant: EisnButtonVariant.text,
            size: EisnButtonSize.small,
            onPressed: onLog,
          ),
          if (canSkip)
            EisnButton(
              label: l10n.planRunSkip,
              variant: EisnButtonVariant.text,
              size: EisnButtonSize.small,
              onPressed: onSkip,
            ),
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
    required this.log,
    required this.onChanged,
    required this.onStart,
    required this.onEditLog,
  });

  final MorningRoutine routine;
  final Set<Exercise> checked;

  /// What was logged after the guided routine, if it was done that way.
  final TrainingLog? log;
  final void Function(Exercise exercise, bool checked) onChanged;

  /// Opens the guided mode for the routine.
  final VoidCallback onStart;

  /// Opens the log sheet for the logged routine.
  final VoidCallback onEditLog;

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
        Padding(
          padding: const EdgeInsets.only(bottom: Space.m),
          child: EisnButton(
            label: l10n.guidedStartRoutine,
            variant: EisnButtonVariant.tonal,
            onPressed: onStart,
          ),
        ),
        if (log case final log?)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: _LogSummary(
              log: log,
              skipped: false,
              adaptation: null,
              canSkip: false,
              padding: EdgeInsets.zero,
              onLog: onEditLog,
              onSkip: () {},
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
