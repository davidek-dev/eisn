import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/time/clock.dart';
import '../../health/data/health_history_repository.dart';
import '../../plan/data/morning_routine_repository.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/data/training_log_repository.dart';
import '../../plan/data/training_session_repository.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/domain/morning_routine.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/plan_week.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/domain/training_session.dart';
import '../../run/data/run_providers.dart';
import '../../run/data/run_repository.dart';
import '../domain/goal.dart';
import '../domain/goal_facts.dart';

part 'goals_provider.g.dart';

/// Remembers which goals were shown, so each is celebrated once.
class SeenGoalsRepository {
  SeenGoalsRepository(this._db);

  static const String key = 'goals.seen';

  final AppDatabase _db;

  Future<Set<String>> load() async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    if (row == null) return {};
    try {
      return {...(jsonDecode(row.value) as List<Object?>).cast<String>()};
    } on Object {
      return {};
    }
  }

  Future<void> save(Set<String> ids) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: key,
          value: jsonEncode(ids.toList()..sort()),
        ),
      );
}

@riverpod
SeenGoalsRepository seenGoalsRepository(Ref ref) =>
    SeenGoalsRepository(ref.watch(appDatabaseProvider));

/// Facts of the runs seen so far. A stored run never changes, so its route
/// is read once per start of the app.
@Riverpod(keepAlive: true)
Map<int, RunFacts> runFactsCache(Ref ref) => {};

/// The facts of every stored run by its id, oldest first.
@riverpod
Future<Map<int, RunFacts>> runFacts(Ref ref) async {
  final cache = ref.watch(runFactsCacheProvider);
  final repository = ref.watch(runRepositoryProvider);
  final history = await ref.watch(runHistoryProvider.future);
  final facts = <int, RunFacts>{};
  for (final run in history.reversed) {
    facts[run.id] = cache[run.id] ??= RunFacts.from(
      startedAt: run.startedAt,
      meters: run.distanceMeters,
      moving: run.movingTime,
      plan: run.intervals,
      route: run.hasRoute ? await repository.route(run.id) : const [],
    );
  }
  return facts;
}

/// All runs that took the same way as the run [id], itself included, oldest
/// first. Empty when the run has no route.
@riverpod
Future<List<RunSummary>> sameWayRuns(Ref ref, int id) async {
  final facts = await ref.watch(runFactsProvider.future);
  final history = await ref.watch(runHistoryProvider.future);
  final mine = facts[id];
  if (mine == null || mine.outline.isEmpty) return const [];
  return [
    for (final run in history.reversed)
      if (run.id == id || mine.sameWay(facts[run.id]!)) run,
  ];
}

/// How far every goal is, from everything stored on the device.
@riverpod
Future<List<GoalProgress>> goals(Ref ref) async {
  final settings = ref.watch(planSettingsProvider);
  final now = ref.watch(nowProvider.select(startOfDay));
  final health = await ref.watch(healthHistoryStoreProvider.future);
  final facts = await ref.watch(runFactsProvider.future);
  final sessionsOf = ref.watch(trainingSessionRepositoryProvider);
  final checksOf = ref.watch(morningRoutineRepositoryProvider);
  final logsOf = ref.watch(trainingLogRepositoryProvider);

  final runs = facts.values.toList();

  final from = DateTime(2020);
  final to = nextMidnight(now);
  final sessions = await sessionsOf.sessionsBetween(from, to);
  final checks = await checksOf.checkedBetween(from, to);
  final logs = await logsOf.logsFor(sessions.map((s) => s.id));
  final done = {
    for (final s in sessions)
      if (s.isCompleted) PlanDate.fromLocal(s.scheduledAt),
    for (final r in runs) PlanDate.fromLocal(r.startedAt),
  };
  final ranOn = {
    for (final s in sessions)
      if (s.isCompleted && s.kind == SessionKind.run)
        PlanDate.fromLocal(s.scheduledAt),
    for (final r in runs) PlanDate.fromLocal(r.startedAt),
  };
  final full = [
    for (final MapEntry(key: day, value: ticked) in checks.entries)
      if (morningRoutine(
        planWeekIndex(day, week1Monday: settings.week1Monday),
      ).exercises.every((d) => ticked.contains(d.exercise)))
        day,
  ];

  var fullWeek = false;
  final mondays = {for (final day in ranOn) day.addDays(1 - day.weekday)};
  for (final monday in mondays) {
    final planned = [
      for (final d in dayPlansForWeek(monday, settings))
        if (d.runWalk != null) d.date,
    ];
    if (planned.length >= 3 && planned.every(ranOn.contains)) fullWeek = true;
  }

  return goalProgress(
    GoalFacts(
      runs: runs,
      trainingDays: {...done, ...full},
      fullRoutines: full.length,
      restedDays: {
        for (final v in health.rested)
          if (v.value >= 4) v.day,
      },
      stoppedForPain: logs.values.any((l) => l.pain == PainLevel.red),
      fullWeek: fullWeek,
    ),
  );
}

/// One goal that was just reached.
typedef NewGoal = ({Goal goal, GoalStep step});

/// Goals reached but not shown yet, the lower metal first.
@riverpod
Future<List<NewGoal>> newGoals(Ref ref) async {
  final all = await ref.watch(goalsProvider.future);
  final seen = await ref.watch(seenGoalsRepositoryProvider).load();
  return [
    for (final p in all)
      for (final s in p.goal.steps.take(p.reached))
        if (!seen.contains('${p.goal.name}.${s.metal.name}'))
          (goal: p.goal, step: s),
  ]..sort((a, b) => a.step.metal.index.compareTo(b.step.metal.index));
}
