// Golden tests: the Dart plan engine against the Python reference.
//
// The fixtures in test/fixtures/golden/ are written by
// tool/reference/plan_generator/export_golden.py and committed, so CI
// needs no Python. When a plan rule changes on purpose, change the
// reference, regenerate the fixtures and commit both together.
import 'dart:convert';
import 'dart:io';

import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_week.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

const _fixtureDir = 'test/fixtures/golden';

Map<String, Object?> _fixture(String name) {
  final file = File('$_fixtureDir/$name');
  if (!file.existsSync()) {
    fail(
      'Golden fixture ${file.path} is missing. Regenerate it with '
      'python tool/reference/plan_generator/export_golden.py',
    );
  }
  return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
}

List<Map<String, Object?>> _records(Map<String, Object?> json, String key) =>
    (json[key]! as List).cast<Map<String, Object?>>();

/// Collects every mismatch, so one run shows all differences.
final class _Diff {
  final _lines = <String>[];

  void check(String where, String field, Object? expected, Object? actual) {
    if (expected != actual) {
      _lines.add('$where $field: expected $expected, actual $actual');
    }
  }

  void expectNone(String source) {
    expect(
      _lines,
      isEmpty,
      reason: 'Dart differs from $source:\n${_lines.join('\n')}',
    );
  }
}

void main() {
  group('run/walk plan matches mk.py', () {
    late Map<String, Object?> fixture;
    late List<Map<String, Object?>> expectedDays;

    setUpAll(() {
      fixture = _fixture('run_walk_mk.json');
      expectedDays = _records(fixture, 'days');
    });

    // Built inside each test, so a StateError fails a named test.
    List<RunWalkDay> generate() => generateRunWalkPlan(
      start: PlanDate.parse(fixture['start']! as String),
      end: PlanDate.parse(fixture['end']! as String),
    );

    test('the engine builds the whole range', () {
      expect(
        [for (final day in generate()) day.date.toString()],
        [for (final day in expectedDays) day['date']],
      );
    });

    test('day by day', () {
      final plan = generate();
      final diff = _Diff();
      for (final (i, expected) in expectedDays.indexed) {
        final where = expected['date']! as String;
        if (i >= plan.length) {
          diff.check(where, 'day', 'present', 'missing');
          continue;
        }
        final day = plan[i];
        final session = day.session;
        diff
          ..check(where, 'date', where, day.date.toString())
          ..check(where, 'weekday', expected['isoWeekday'], day.date.weekday)
          ..check(
            where,
            'type',
            expected['type'],
            session?.kind.name ?? 'rest',
          );
        if (session == null || expected['type'] == 'rest') continue;
        final interval = session.interval;
        diff
          ..check(where, 'repeats', expected['repeats'], interval.repeats)
          ..check(
            where,
            'runSeconds',
            expected['runSeconds'],
            interval.runSeconds,
          )
          ..check(
            where,
            'walkSeconds',
            expected['walkSeconds'],
            interval.walkSeconds,
          )
          ..check(
            where,
            'totalMinutes',
            expected['totalMinutes'],
            session.totalMinutes,
          )
          ..check(
            where,
            'followUp',
            expected['followUp'],
            session.followUp.name,
          );
      }
      diff.expectNone('mk.py');
    });
  });

  group('morning routine and week index match sessions.py and gen.py', () {
    late PlanDate week1Monday;
    late List<Map<String, Object?>> weeks;

    setUpAll(() {
      final fixture = _fixture('morning_routine_sessions.json');
      week1Monday = PlanDate.parse(fixture['week1Monday']! as String);
      weeks = _records(fixture, 'weeks');
    });

    test('week by week, step by step', () {
      final diff = _Diff();
      for (final expected in weeks) {
        final week = expected['week']! as int;
        final where = 'week $week';
        final monday = mondayOfPlanWeek(week, week1Monday: week1Monday);
        final routine = morningRoutine(week);
        diff
          ..check(where, 'monday', expected['monday'], monday.toString())
          ..check(
            where,
            'planWeekIndex(monday)',
            week,
            planWeekIndex(monday, week1Monday: week1Monday),
          )
          ..check(where, 'level', expected['level'], routine.level)
          ..check(where, 'deload', expected['deload'], isDeloadWeek(week))
          ..check(where, 'reduced', expected['reduced'], isReducedWeek(week))
          ..check(
            where,
            'routine.isReduced',
            expected['reduced'],
            routine.isReduced,
          )
          ..check(where, 'minutes', expected['minutes'], routine.totalMinutes);

        final steps = _records(expected, 'steps');
        final doses = routine.exercises;
        diff.check(where, 'step count', steps.length, doses.length);
        for (final (i, step) in steps.indexed) {
          if (i >= doses.length) break;
          _checkStep(diff, '$where step ${i + 1}', step, doses[i]);
        }
      }
      diff.expectNone('sessions.py/gen.py');
    });
  });
}

void _checkStep(
  _Diff diff,
  String where,
  Map<String, Object?> step,
  ExerciseDose dose,
) {
  final unit = dose.reps != null ? 'reps' : 'seconds';
  diff
    ..check(where, 'exercise', step['exercise'], dose.exercise.name)
    ..check(where, 'variant', step['variant'], dose.variant?.name)
    ..check(where, 'sets', step['sets'], dose.sets)
    ..check(where, 'unit', step['unit'], unit)
    ..check(where, 'amount', step['amount'], dose.reps ?? dose.holdSeconds)
    ..check(where, 'perSide', step['perSide'], dose.perSide)
    ..check(where, 'restSeconds', step['restSeconds'], dose.restSeconds);
  // With reps, holdSeconds is the hold per rep (for example "2 s oben
  // halten"); with seconds it is the amount itself, checked above.
  if (unit == 'reps') {
    diff.check(where, 'holdSeconds', step['holdSeconds'], dose.holdSeconds);
  }
}
