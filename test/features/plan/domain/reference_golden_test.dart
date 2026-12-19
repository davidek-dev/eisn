// Golden tests: the Dart plan engine against the Python reference.
//
// The fixtures in test/fixtures/golden/ are written by
// tool/reference/plan_generator/export_golden.py and committed, so CI
// needs no Python. When a plan rule changes on purpose, change the
// reference, regenerate the fixtures and commit both together.
import 'dart:convert';
import 'dart:io';

import 'package:eisn/features/plan/domain/morning_routine.dart';
import 'package:eisn/features/plan/domain/plan_date.dart';
import 'package:eisn/features/plan/domain/plan_week.dart';
import 'package:eisn/features/plan/domain/run_walk_plan.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _fixture(String name) =>
    jsonDecode(File('test/fixtures/golden/$name').readAsStringSync())
        as Map<String, Object?>;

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
    final fixture = _fixture('run_walk_mk.json');
    final expectedDays = (fixture['days']! as List)
        .cast<Map<String, Object?>>();
    final plan = generateRunWalkPlan(
      start: PlanDate.parse(fixture['start']! as String),
      end: PlanDate.parse(fixture['end']! as String),
    );

    test('covers the same dates', () {
      expect(
        [for (final day in plan) day.date.toString()],
        [for (final day in expectedDays) day['date']],
      );
    });

    test('day by day', () {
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
        diff
          ..check(
            where,
            'repeats',
            expected['repeats'],
            session.interval.repeats,
          )
          ..check(
            where,
            'runSeconds',
            expected['runSeconds'],
            session.interval.runSeconds,
          )
          ..check(
            where,
            'walkSeconds',
            expected['walkSeconds'],
            session.interval.walkSeconds,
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
    final fixture = _fixture('morning_routine_sessions.json');
    final week1Monday = PlanDate.parse(fixture['week1Monday']! as String);
    final weeks = (fixture['weeks']! as List).cast<Map<String, Object?>>();

    test('week by week', () {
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
          ..check(where, 'minutes', expected['minutes'], routine.totalMinutes);

        // Cat-cow and world's greatest stretch open every level and carry
        // no "sets x amount" in the reference; the rest follow in order.
        final doses = routine.exercises.skip(2).toList();
        final expectedDoses = (expected['doses']! as List)
            .cast<Map<String, Object?>>();
        diff.check(where, 'dose count', expectedDoses.length, doses.length);
        for (final (i, dose) in doses.indexed) {
          if (i >= expectedDoses.length) break;
          final field = '${dose.exercise.name} (step ${i + 3})';
          diff
            ..check(where, '$field sets', expectedDoses[i]['sets'], dose.sets)
            ..check(
              where,
              '$field amount',
              expectedDoses[i]['amount'],
              dose.reps ?? dose.holdSeconds,
            );
        }
      }
      diff.expectNone('sessions.py/gen.py');
    });
  });
}
