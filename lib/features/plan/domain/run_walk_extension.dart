/// The progression after the 12 runs of `mk.py`: one long run a week that
/// grows by at most 10 % a week up to a peak, then a two week taper.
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
  /// The loading weeks grow evenly from [referenceLongRunSeconds] to
  /// [peakSeconds], so a plan with more weeks grows more gently. A plan too
  /// short for the peak grows by [maxWeeklyGrowth] and stays below the peak:
  /// the plan never grows faster to make it. The last [taperWeeks] weeks
  /// taper.
  ///
  /// The first loading week grows from [base], which is the longest run the
  /// plan can start with, see [extensionBaseSeconds].
  List<int> longRunSeconds(
    PlanDate firstMonday, {
    int base = referenceLongRunSeconds,
  }) {
    final weeks = weeksBetween(firstMonday, endDate);
    if (weeks <= 0) return const [];
    final taper = math.min(taperWeeks, weeks);
    final loading = weeks - taper;
    final growth = loading == 0 || peakSeconds <= base
        ? 1.0
        : math.min(maxWeeklyGrowth, math.pow(peakSeconds / base, 1 / loading));
    final result = <int>[];
    var previous = base;
    for (var week = 0; week < loading; week++) {
      final target = (base * math.pow(growth, week + 1)).floor();
      // The cap is checked on whole seconds, so rounding never lets a week
      // pass +10 % over the one before.
      previous = math.min(target, (previous * maxWeeklyGrowth).floor());
      result.add(previous);
    }
    for (var i = 0; i < taper; i++) {
      result.add(
        (previous * taperShares[taperShares.length - taper + i]).floor(),
      );
    }
    return List.unmodifiable(result);
  }

  /// The easy run time that goes with a long run of [longRun] seconds.
  static int easySeconds(int longRun) => (longRun * easyShare).floor();
}

/// The long run the extension grows from, in seconds.
///
/// A week of the extension is one long run plus easy runs of [easyShare] of
/// it, which is not the shape of a reference week. The first weeks of the
/// extension grow from this base by up to 10 % a week, and two weeks can
/// mix. So that no seven days of the first weeks are more than 10 % more
/// running than the last seven days of the reference ([previousWeekSeconds]
/// of run time on [runDaysPerWeek] run days), the base is the long run whose
/// week is [maxWeeklyGrowth] smaller than that, but not above the longest
/// reference run. Without any run in those seven days it is the first run of
/// the reference tables.
int extensionBaseSeconds(int previousWeekSeconds, int runDaysPerWeek) {
  if (previousWeekSeconds <= 0) return referenceFirstRunSeconds;
  final perLongRun = 1 + (runDaysPerWeek - 1) * easyShare;
  return math.max(
    referenceFirstRunSeconds,
    math.min(
      referenceLongRunSeconds,
      (previousWeekSeconds / perLongRun / maxWeeklyGrowth).floor(),
    ),
  );
}

/// Monday of the week of [date].
PlanDate mondayOf(PlanDate date) => date.addDays(-(date.weekday - 1));

/// Number of calendar weeks (Monday to Sunday) from the week of [from] to
/// the week of [to], both inclusive. Zero or negative when [to] is in an
/// earlier week than [from].
int weeksBetween(PlanDate from, PlanDate to) =>
    mondayOf(from).daysUntil(mondayOf(to)) ~/ 7 + 1;
