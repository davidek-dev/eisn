/// The progression after the 12 runs of `mk.py`: one long run a week that
/// grows by at most 10 % a week up to a peak, with a deload week every 4th
/// plan week, then a two week taper.
///
/// The rules, their sources and every number that is only a heuristic are
/// in `docs/sources/plan-length.md`, `docs/sources/open-decisions.md`
/// (OD-1, OD-2, OD-11, OD-16, OD-17) and `docs/adr/0003-plan-length.md`.
///
/// This file only holds the numbers (seconds of running per week). Turning
/// them into sessions and days is `generateRunWalkPlan`.
library;

import 'dart:math' as math;

import 'plan_date.dart';
import 'run_walk_plan.dart' show realizedRunSeconds;

/// Run time in seconds of the longest main run in the reference tables
/// (7 x 120 s). The extension grows from here.
const int referenceLongRunSeconds = 840;

/// Run time in seconds of the first run of the reference tables (6 x 60 s).
const int referenceFirstRunSeconds = 360;

/// Run time in seconds of the longest easy run in the reference tables
/// (6 x 90 s).
const int referenceEasyRunSeconds = 540;

/// Most the long run, and with it the weekly run time, may grow from one
/// week to the next: +10 % (OD-1, OD-2, OD-11). Conservative on purpose.
const double maxWeeklyGrowth = 1.10;

/// Weeks of taper at the end of a plan with a target (Bosquet 2007).
const int taperWeeks = 2;

/// Share of the peak week's run time in each taper week. Bosquet 2007 found
/// the best taper to be 2 weeks with 41 to 60 % less volume. The first week
/// takes the lower end (-41 %), the second the upper end (-60 %). How the
/// reduction is split between the two weeks is this app's choice, and the
/// study was in trained athletes (OD-17).
const List<double> taperShares = [0.59, 0.40];

/// Every 4th plan week is a deload week (`docs/sources/deload.md`, OD-3):
/// the owner decided on 2026-12-20 to keep the rule of the superseded plan.
const int deloadEvery = 4;

/// Run time of a deload week as a share of the last loading week. The
/// rhythm is unsourced coaching practice; the 20 % is this app's choice,
/// in the range of the step-back weeks of the Higdon novice plans
/// (secondary source) and not tested against a study (OD-3).
const double deloadShare = 0.8;

/// Whether loading week [week] of an extension (0 is the first) with
/// [loading] loading weeks is a deload week. [firstWeekNumber] is the plan
/// week number of week 0. The first and the last loading week are never
/// deload weeks, so the handover and the peak stay as planned.
bool isDeloadExtensionWeek(int week, int loading, int firstWeekNumber) =>
    week >= 1 &&
    week < loading - 1 &&
    (firstWeekNumber + week) % deloadEvery == 0;

/// How many loading weeks of [loading] grow the long run: all but the first
/// and the deload weeks.
int growthSteps(int loading, int firstWeekNumber) => [
  for (var week = 1; week < loading; week++)
    if (!isDeloadExtensionWeek(week, loading, firstWeekNumber)) week,
].length;

/// Easy run time as a share of the long run: the last easy run of the
/// reference tables is 540 s against 840 s. A heuristic of this app.
const double easyShare = referenceEasyRunSeconds / referenceLongRunSeconds;

/// Where the progression ends: a [peakSeconds] long run in the last
/// loading week before the taper, and the last day of the plan.
final class RunWalkExtension {
  RunWalkExtension({required this.endDate, required this.peakSeconds});

  /// Last day of the plan, a race for example. The plan has no run after it.
  final PlanDate endDate;

  /// Run time in seconds of the long run in the last loading week.
  final int peakSeconds;

  /// The run time of the long run in each plan week from [firstMonday] to
  /// the week of [endDate], inclusive. Empty when [endDate] lies before
  /// [firstMonday].
  ///
  /// The first week is [firstWeek], which is chosen so that the handover
  /// from the reference tables is within the weekly limit, see
  /// `extensionFirstWeekSeconds`. The loading weeks after it grow evenly to
  /// [peakSeconds], so a plan with more weeks grows more gently. A plan too
  /// short for the peak grows by [maxWeeklyGrowth] and stays below the peak:
  /// the plan never grows faster to make it. Every [deloadEvery]th plan week
  /// ([firstWeekNumber] is the number of the week of [firstMonday], counted
  /// from the plan's first week) is a deload week at [deloadShare] of the
  /// last loading week and does not grow; the week after it grows from the
  /// last loading week, not from the deload week. The last [taperWeeks]
  /// weeks taper.
  List<int> longRunSeconds(
    PlanDate firstMonday, {
    int firstWeek = referenceLongRunSeconds,
    int firstWeekNumber = 1,
  }) {
    final weeks = weeksBetween(firstMonday, endDate);
    if (weeks <= 0) return const [];
    final taper = math.min(taperWeeks, weeks);
    final loading = weeks - taper;
    final steps = growthSteps(loading, firstWeekNumber);
    final growth = steps <= 0 || peakSeconds <= firstWeek
        ? 1.0
        : math.min(
            maxWeeklyGrowth,
            math.pow(peakSeconds / firstWeek, 1 / steps),
          );
    final result = <int>[];
    var chain = firstWeek;
    var step = 0;
    for (var week = 0; week < loading; week++) {
      if (week == 0) {
        result.add(chain);
      } else if (isDeloadExtensionWeek(week, loading, firstWeekNumber)) {
        result.add((chain * deloadShare).floor());
      } else {
        step++;
        var candidate = math.min(
          (firstWeek * math.pow(growth, step)).floor(),
          (chain * maxWeeklyGrowth).floor(),
        );
        // The cap is checked on the run time the sessions really have: each
        // block is rounded down to 15 s, which can make a week grow faster
        // than its target. The long run and the easy run are both held to
        // +10 % over the last loading week, so the sum is too.
        final longLimit = (realizedRunSeconds(chain) * maxWeeklyGrowth).floor();
        final easyLimit =
            (realizedRunSeconds(easySeconds(chain)) * maxWeeklyGrowth).floor();
        while (candidate > chain &&
            (realizedRunSeconds(candidate) > longLimit ||
                realizedRunSeconds(easySeconds(candidate)) > easyLimit)) {
          candidate--;
        }
        chain = math.max(candidate, chain);
        result.add(chain);
      }
    }
    for (var i = 0; i < taper; i++) {
      result.add((chain * taperShares[taperShares.length - taper + i]).floor());
    }
    return List.unmodifiable(result);
  }

  /// The easy run time that goes with a long run of [longRun] seconds.
  static int easySeconds(int longRun) => (longRun * easyShare).floor();
}

/// Monday of the week of [date].
PlanDate mondayOf(PlanDate date) => date.addDays(-(date.weekday - 1));

/// Number of calendar weeks (Monday to Sunday) from the week of [from] to
/// the week of [to], both inclusive. Zero or negative when [to] is in an
/// earlier week than [from].
int weeksBetween(PlanDate from, PlanDate to) =>
    mondayOf(from).daysUntil(mondayOf(to)) ~/ 7 + 1;
