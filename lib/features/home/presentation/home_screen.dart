import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/icons.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../../goals/data/goals_provider.dart';
import '../../goals/domain/goal_facts.dart';
import '../../goals/presentation/goal_view.dart';
import '../../guided/domain/guided_source.dart';
import '../../guided/presentation/guided_routes.dart';
import '../../health/data/health_history_repository.dart';
import '../../health/domain/health_history.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/running_goal.dart';
import '../../plan/presentation/run_names.dart';
import '../../plan/presentation/selected_day.dart';
import '../../plan/presentation/today_view_model.dart';
import '../../plan/presentation/training_ring.dart';
import '../../run/data/run_providers.dart';
import '../../run/data/run_repository.dart';
import '../../run/presentation/run_routes.dart';
import 'home_history.dart';
import 'home_panels.dart';
import 'home_week.dart';

/// First screen of the app: the week, one big picture to swipe, a start
/// button that always stays in reach, and more numbers below.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenCalendar,
    required this.onOpenDay,
    required this.onOpenSettings,
    required this.onOpenSleep,
    required this.onOpenBody,
    required this.onOpenRuns,
    required this.onOpenGoals,
    this.footer,
  });

  final VoidCallback onOpenCalendar;

  /// Opens the chosen day with its intervals, routine and log.
  final VoidCallback onOpenDay;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenSleep;
  final VoidCallback onOpenBody;
  final VoidCallback onOpenRuns;
  final VoidCallback onOpenGoals;
  final Widget? footer;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _pages = PageController();
  late final AppLifecycleListener _lifecycle;
  int _page = 0;

  /// The last day that loaded, shown while the next one loads.
  DayState? _last;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(healthHistoryStoreProvider.notifier).sync());
      _showRecovered(ref.read(recoveredRunProvider));
    });
  }

  void _resume() {
    // The app may come back on a later day than it was left.
    unawaited(ref.read(todayViewModelProvider.notifier).checkForNewDay());
    unawaited(ref.read(healthHistoryStoreProvider.notifier).sync());
  }

  void _showRecovered(int? id) {
    if (id == null) return;
    showEisnToast(
      context,
      message: AppLocalizations.of(context).runRecovered,
    );
    ref.read(recoveredRunProvider.notifier).seen();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) => _pages.animateToPage(
    page,
    duration: Motion.of(context, Motion.base) + const Duration(milliseconds: 1),
    curve: Motion.move,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final selected = ref.watch(selectedDayProvider);
    final day = ref.watch(dayViewModelProvider(selected));
    // Today stays loaded while another day is shown.
    if (selected != null) ref.listen(todayViewModelProvider, (_, _) {});
    if (day.value case final value?) _last = value;
    final shown = day.value ?? _last;
    final runs = ref.watch(runHistoryProvider).value ?? const <RunSummary>[];
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.only(top: Space.m, bottom: bottom + 64 + 60),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: nightGutter),
              child: Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wordmark(size: EisnType.head),
                    ),
                  ),
                  EisnIconButton(
                    icon: EisnIcons.plan,
                    label: l10n.homeOpenCalendar,
                    color: EisnNight.quiet,
                    onPressed: widget.onOpenCalendar,
                  ),
                  EisnIconButton(
                    icon: EisnIcons.account,
                    label: l10n.settingsOpen,
                    color: EisnNight.quiet,
                    onPressed: widget.onOpenSettings,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.s),
            HomeWeek(
              onPicked: () {
                if (_page != 0) _goTo(0);
              },
            ),
            const SizedBox(height: Space.m),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: SizedBox(
                height: homePanelHeight,
                child: PageView(
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: [
                    _ring(context, day, shown),
                    RunsPanel(
                      runs: runs,
                      nextMinutes: ref.watch(nextRunMinutesProvider(8)),
                      goal: _goal(l10n),
                    ),
                    WeeksPanel(
                      days: ref.watch(trainedDaysProvider).value ?? const {},
                      today: PlanDate.fromLocal(
                        ref.watch(todayViewModelProvider).value?.date ??
                            DateTime.now(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, name) in [
                  l10n.homePageDay,
                  l10n.homePageRuns,
                  l10n.homePageWeeks,
                ].indexed)
                  Semantics(
                    button: true,
                    selected: i == _page,
                    label: name,
                    excludeSemantics: true,
                    onTap: () => _goTo(i),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _goTo(i),
                      child: SizedBox.square(
                        dimension: Sizes.tapTarget,
                        child: Center(
                          child: CircleAvatar(
                            radius: 3.5,
                            backgroundColor: i == _page
                                ? EisnNight.text
                                : EisnNight.faint,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: nightGutter),
              child: _Tiles(
                runs: runs,
                onOpenSleep: widget.onOpenSleep,
                onOpenBody: widget.onOpenBody,
                onOpenRuns: widget.onOpenRuns,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                nightGutter,
                Space.m,
                nightGutter,
                0,
              ),
              child: _GoalTile(onTap: widget.onOpenGoals),
            ),
            if (widget.footer case final footer?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: nightGutter),
                child: footer,
              ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.2],
                colors: [ink.ground.withValues(alpha: 0), ink.ground],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                nightGutter,
                24,
                nightGutter,
                bottom + Space.s,
              ),
              child: shown == null
                  ? const SizedBox(height: 64)
                  : _action(context, shown, runs),
            ),
          ),
        ),
      ],
    );
  }

  Widget _ring(
    BuildContext context,
    AsyncValue<DayState> day,
    DayState? shown,
  ) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    if (day.hasError && !day.isLoading) {
      return Center(
        child: Text(l10n.planLoadError, style: EisnType.plain(EisnType.body)),
      );
    }
    if (shown == null) return const Center(child: EisnDotLoader());
    final look = HomeDayLook.of(shown);
    final tone = switch (look) {
      HomeDayLook.today => ink.accent,
      HomeDayLook.done => ink.secondary,
      HomeDayLook.missed => EisnNight.missed,
      HomeDayLook.coming => EisnNight.planned,
    };
    final soft = Color.lerp(tone, ink.ground, 0.5)!;
    final run = shown.plan.runWalk;
    final routine = shown.plan.morningRoutine;
    final title = run != null
        ? l10n.runShortName(run)
        : routine != null
        ? l10n.homeRoutine
        : l10n.restDay;
    final minutes = run?.totalMinutes ?? routine?.totalMinutes;
    return RingPanel(
      dots: run != null
          ? ringDots(ringPartsOf(run), (
              run: tone,
              soft: soft,
              stretch: look == HomeDayLook.today ? ink.secondary : soft,
            ))
          : routineRingDots(
              look == HomeDayLook.today || look == HomeDayLook.done
                  ? ink.rest
                  : tone,
              routine == null ? EisnNight.faint : soft,
            ),
      minutes: minutes,
      title: title,
      label: [
        DateFormat.EEEE().format(shown.date),
        title,
        if (minutes != null) l10n.planRunSubtitle(minutes),
        l10n.homeOpenDay,
      ].join(', '),
      onTap: widget.onOpenDay,
    );
  }

  Widget _action(BuildContext context, DayState day, List<RunSummary> runs) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    NightButton quiet(String label, VoidCallback onPressed) => NightButton(
      label: label,
      color: EisnNight.selected,
      ink: EisnNight.text,
      onPressed: onPressed,
    );
    NightButton start(String label, VoidCallback onPressed) => NightButton(
      label: label,
      color: ink.accent,
      ink: ink.ground,
      icon: EisnGlyphs.play,
      onPressed: onPressed,
    );
    final stored = [
      for (final r in runs)
        if (PlanDate.fromLocal(r.startedAt) == PlanDate.fromLocal(day.date)) r,
    ].firstOrNull;
    if (stored != null && (day.isRunDone || day.plan.runWalk == null)) {
      return quiet(
        l10n.homeSeeRun,
        () => context.push(runDetailPath(stored.id)),
      );
    }
    return switch (day.relation) {
      DayRelation.upcoming => quiet(
        l10n.homeBackToToday,
        ref.read(selectedDayProvider.notifier).showToday,
      ),
      DayRelation.past => quiet(
        day.plan.runWalk != null && !day.isRunDone && !day.isRunSkipped
            ? l10n.homeLogOrSkip
            : l10n.homeOpenDay,
        widget.onOpenDay,
      ),
      DayRelation.today when day.plan.runWalk != null && day.isRunDone =>
        quiet(l10n.homeOpenDay, widget.onOpenDay),
      DayRelation.today when day.plan.runWalk != null => start(
        l10n.runLiveStart,
        () => context.push(runPath),
      ),
      DayRelation.today
          when day.plan.morningRoutine != null &&
              HomeDayLook.of(day) != HomeDayLook.done =>
        start(
          l10n.runLiveStart,
          () => context.push(guidedPath(GuidedSource.routine)),
        ),
      DayRelation.today => quiet(
        l10n.homeFreeRun,
        () => context.push(runPath),
      ),
    };
  }

  String? _goal(AppLocalizations l10n) {
    final settings = ref.watch(planSettingsProvider);
    final distance = settings.goalDistance;
    final end = settings.endDate;
    if (distance == null || end == null) return null;
    return l10n.homeGoal(
      l10n.raceName(distance),
      DateFormat.MMMM().format(end.toLocalDateTime()).toLowerCase(),
    );
  }
}

/// The goal closest to being reached, leading to all of them.
class _GoalTile extends ConsumerWidget {
  const _GoalTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goals = ref.watch(goalsProvider).value;
    final next = goals == null ? null : nextGoal(goals);
    final step = next?.next;
    return NightTile(
      onTap: onTap,
      child: Row(
        children: [
          if (step != null) ...[
            SizedBox.square(
              dimension: 72,
              child: GoalPicture(
                goal: next!.goal,
                metal: step.metal,
                progress: next.share,
                reached: true,
              ),
            ),
            const SizedBox(width: Space.m),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step == null
                      ? l10n.goalsTitle
                      : l10n.goalNext(l10n.goalStepTitle(next!.goal, step)),
                  style: EisnType.plain(EisnType.lead),
                ),
                if (step != null)
                  Text(
                    l10n.goalProgressText(next!),
                    style: EisnType.plain(
                      EisnType.small,
                      color: EisnNight.quiet,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The numbers below the picture.
class _Tiles extends ConsumerWidget {
  const _Tiles({
    required this.runs,
    required this.onOpenSleep,
    required this.onOpenBody,
    required this.onOpenRuns,
  });

  final List<RunSummary> runs;
  final VoidCallback onOpenSleep;
  final VoidCallback onOpenBody;
  final VoidCallback onOpenRuns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final health =
        ref.watch(healthHistoryStoreProvider).value ?? HealthHistory.empty;
    final now =
        ref.watch(todayViewModelProvider).value?.date ?? DateTime.now();
    final today = PlanDate.fromLocal(now);
    final from = today.addDays(-6);
    final km = [
      for (var i = 0; i < 7; i++)
        runs
                .where(
                  (r) =>
                      PlanDate.fromLocal(r.startedAt) == from.addDays(i),
                )
                .fold(0.0, (sum, r) => sum + r.distanceMeters) /
            1000,
    ];
    final week = km.fold(0.0, (a, b) => a + b);
    final longest =
        runs.fold(0.0, (m, r) => r.distanceMeters > m ? r.distanceMeters : m) /
        1000;
    final sleep = health.sleep.lastOrNull;
    final weight = health.weight.lastOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NightTile(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.homeRested, style: EisnType.plain(EisnType.lead)),
              RestedDots(
                value: health.restedOn(today),
                labelOf: l10n.homeRestedValue,
                onChanged: ref
                    .read(healthHistoryStoreProvider.notifier)
                    .setRested,
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: NightTile(
                  minHeight: 128,
                  color: ink.calmGround,
                  onTap: onOpenRuns,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(
                        height: 34,
                        child: DotPicture(
                          size: const Size(130, 42),
                          dots: [
                            for (final (i, v) in km.indexed)
                              Dot(
                                9 + i * 18.6,
                                21,
                                v == 0
                                    ? 2.2
                                    : 4 + (v / (longest + 0.1)) * 4.5,
                                v == 0
                                    ? ink.calmLow
                                    : i == 6
                                    ? ink.accent
                                    : ink.calm,
                              ),
                          ],
                        ),
                      ),
                      NightValue(week.toStringAsFixed(1), l10n.homeKmWeek),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: NightTile(
                  minHeight: 128,
                  color: ink.accent,
                  onTap: onOpenRuns,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.homeLongest,
                        style: EisnType.plain(
                          EisnType.body,
                          color: ink.ground,
                          weight: FontWeight.w400,
                        ),
                      ),
                      NightValue(
                        longest.toStringAsFixed(1),
                        l10n.runLiveUnitKm,
                        color: ink.ground,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: NightTile(
                  minHeight: 100,
                  onTap: onOpenSleep,
                  child: NightValue(
                    sleep == null ? '-' : l10n.hoursText(sleep.value),
                    l10n.homeSleep,
                  ),
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: NightTile(
                  minHeight: 100,
                  onTap: onOpenBody,
                  child: NightValue(
                    weight == null ? '-' : weight.value.toStringAsFixed(1),
                    l10n.homeKg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

extension HomeTexts on AppLocalizations {
  /// Hours as a clock, such as "7:24".
  String hoursText(double hours) {
    final minutes = (hours * 60).round();
    return '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';
  }

  String raceName(RaceDistance distance) => switch (distance) {
    RaceDistance.fiveKm => planDistance5k,
    RaceDistance.tenKm => planDistance10k,
    RaceDistance.halfMarathon => planDistanceHalf,
    RaceDistance.marathon => planDistanceMarathon,
  };
}
