import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../../plan/data/morning_routine_repository.dart';
import '../../plan/data/plan_settings_provider.dart';
import '../../plan/data/training_session_repository.dart';
import '../../plan/domain/day_plan.dart';
import '../../plan/domain/plan_date.dart';
import '../../plan/domain/training_session.dart';
import '../../plan/presentation/week_view_model.dart';
import '../../run/data/run_providers.dart';

part 'home_history.g.dart';

/// Weeks shown in the picture of training days.
const homeWeeks = 12;

/// What was trained on a day.
enum TrainedDay { run, other }

/// The training days of the last [homeWeeks] weeks, this week last. A day
/// with only a few routine exercises counts once at least half are ticked.
@riverpod
Future<Map<PlanDate, TrainedDay>> trainedDays(Ref ref) async {
  final now = ref.watch(nowProvider.select(startOfDay));
  // Every stored change of a day refreshes the week, and with it this.
  ref.watch(weekViewModelProvider(0));
  final today = PlanDate.fromLocal(now);
  final monday = today.addDays(1 - today.weekday - 7 * (homeWeeks - 1));
  final start = monday.toLocalDateTime();
  final end = today.addDays(1).toLocalDateTime();
  final sessions = await ref
      .watch(trainingSessionRepositoryProvider)
      .sessionsBetween(start, end);
  final checks = await ref
      .watch(morningRoutineRepositoryProvider)
      .checkedBetween(start, end);
  final runs = await ref.watch(runHistoryProvider.future);
  final result = <PlanDate, TrainedDay>{
    for (final e in checks.entries)
      if (e.value.length >= 4) e.key: TrainedDay.other,
  };
  for (final s in sessions.where((s) => s.isCompleted)) {
    final day = PlanDate.fromLocal(s.scheduledAt);
    if (s.kind == SessionKind.run) {
      result[day] = TrainedDay.run;
    } else {
      result.putIfAbsent(day, () => TrainedDay.other);
    }
  }
  for (final r in runs) {
    final day = PlanDate.fromLocal(r.startedAt);
    if (!day.isBefore(monday)) result[day] = TrainedDay.run;
  }
  return result;
}

/// Minutes of the next planned runs after today, at most [count], looking
/// three weeks ahead.
@riverpod
List<int> nextRunMinutes(Ref ref, int count) {
  final today = PlanDate.fromLocal(ref.watch(nowProvider.select(startOfDay)));
  final settings = ref.watch(planSettingsProvider);
  final result = <int>[];
  final monday = today.addDays(1 - today.weekday);
  for (var week = 0; week < 4 && result.length < count; week++) {
    for (final day in dayPlansForWeek(monday.addDays(week * 7), settings)) {
      if (!day.date.isAfter(today) || result.length >= count) continue;
      if (day.runWalk case final run?) {
        result.add(run.totalMinutes - run.followUpMinutes);
      }
    }
  }
  return result;
}
