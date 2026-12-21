import 'package:eisn/features/guided/domain/guided_session.dart';
import 'package:eisn/features/guided/domain/guided_step.dart';
import 'package:eisn/features/plan/domain/exercise_dose.dart';
import 'package:eisn/features/run/domain/run_interval_plan.dart';
import 'package:eisn/features/run/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 7);
  DateTime at(int s) => t0.add(Duration(seconds: s));
  Duration sec(int s) => Duration(seconds: s);

  GuidedStep hold(Exercise e, int s) => GuidedStep(
    kind: GuidedStepKind.work,
    exercise: e,
    holdSeconds: s,
    duration: sec(s),
  );
  GuidedStep rest(int s) =>
      GuidedStep(kind: GuidedStepKind.rest, duration: sec(s));
  GuidedStep reps(Exercise e, int n) =>
      GuidedStep(kind: GuidedStepKind.work, exercise: e, reps: n);

  // hold 10 s, rest 5 s, counted set, hold 8 s.
  GuidedSession session() => GuidedSession.ready([
    hold(Exercise.plank, 10),
    rest(5),
    reps(Exercise.catCow, 10),
    hold(Exercise.sidePlank, 8),
  ]);

  test('start enters the first step and reports it', () {
    final s = session().start(at(0));
    expect(s.state, GuidedSessionState.running);
    expect(s.index, 0);
    expect(s.events.single, isA<PhaseChanged>());
    expect((s.events.single as PhaseChanged).phase, RunPhase.run);
    expect(s.remaining(at(0)), sec(10));
  });

  test('the countdown and progress follow the clock', () {
    final s = session().start(at(0));
    expect(s.remaining(at(4)), sec(6));
    expect(s.progress(at(5)), closeTo(0.5, 1e-9));
  });

  test('a timed step moves on by itself and the rest is a walk phase', () {
    final s = session().start(at(0)).tick(at(10));
    expect(s.index, 1);
    expect(s.completed, {0});
    final event = s.events.single as PhaseChanged;
    expect(event.phase, RunPhase.walk);
    expect(event.segmentIndex, 1);
    expect(s.tick(at(11)).events, isEmpty);
  });

  test('a counted set waits for done and has no countdown', () {
    var s = session().start(at(0)).tick(at(10)).tick(at(15));
    expect(s.index, 2);
    expect(s.remaining(at(15)), isNull);
    s = s.tick(at(500));
    expect(s.index, 2);
    s = s.done(at(501));
    expect(s.index, 3);
    expect(s.completed, containsAll([0, 1, 2]));
    expect((s.events.single as PhaseChanged).phase, RunPhase.run);
  });

  test('a gap longer than several steps lands once and reports one switch', () {
    // The phone slept for 12 s: hold (10 s) and 2 s of the rest passed.
    final s = session().start(at(0)).tick(at(12));
    expect(s.index, 1);
    expect(s.remaining(at(12)), sec(3));
    expect(s.events, hasLength(1));
    // Slept past the rest too: lands on the counted set, one event.
    final later = session().start(at(0)).tick(at(100));
    expect(later.index, 2);
    expect(later.events, hasLength(1));
  });

  test('the end of the last timed step finishes with the finish event', () {
    var s = session().start(at(0)).tick(at(15)).done(at(16));
    s = s.tick(at(24));
    expect(s.state, GuidedSessionState.finished);
    expect(s.events.single, isA<PlanCompleted>());
    expect(s.completed, {0, 1, 2, 3});
    // Active time stops at the real end, 8 s after the counted set ended.
    expect(s.activeTime(at(999)), sec(24));
  });

  test('pause stops the countdown, resume goes on', () {
    var s = session().start(at(0)).pause(at(4));
    expect(s.state, GuidedSessionState.paused);
    expect(s.tick(at(60)).index, 0);
    expect(s.remaining(at(60)), sec(6));
    s = s.resume(at(60));
    expect(s.remaining(at(62)), sec(4));
    expect(s.tick(at(66)).index, 1);
  });

  test('skip moves on without counting the step as done', () {
    final s = session().start(at(0)).skip(at(2));
    expect(s.index, 1);
    expect(s.completed, isEmpty);
    expect(s.remaining(at(2)), sec(5));
  });

  test('skip on the last step finishes', () {
    var s = session().start(at(0));
    for (var i = 0; i < 3; i++) {
      s = s.skip(at(i));
    }
    s = s.skip(at(3));
    expect(s.isFinished, isTrue);
    expect(s.events.single, isA<PlanCompleted>());
  });

  test('back restarts a step that has run for a while', () {
    final s = session().start(at(0)).tick(at(10)).tick(at(14)).back(at(14));
    expect(s.index, 1);
    expect(s.remaining(at(14)), sec(5));
    expect(s.events, isEmpty);
  });

  test('back right after a switch goes to the step before', () {
    final s = session().start(at(0)).tick(at(10)).back(at(11));
    expect(s.index, 0);
    expect(s.remaining(at(11)), sec(10));
    expect(s.completed, isEmpty);
    expect(s.events.single, isA<PhaseChanged>());
  });

  test('back on the first step restarts it', () {
    final s = session().start(at(0)).back(at(1));
    expect(s.index, 0);
    expect(s.remaining(at(1)), sec(10));
  });

  test('back works while paused and keeps the clock stopped', () {
    final s = session().start(at(0)).pause(at(6)).back(at(30));
    expect(s.state, GuidedSessionState.paused);
    expect(s.remaining(at(99)), sec(10));
  });

  test('finish ends early and keeps what was done', () {
    final s = session().start(at(0)).tick(at(10)).finish(at(12));
    expect(s.isFinished, isTrue);
    expect(s.completed, {0});
    expect(s.activeTime(at(100)), sec(12));
    expect(s.events, isEmpty);
  });

  test('commands in the wrong state do nothing', () {
    final ready = session();
    expect(ready.pause(at(0)).state, GuidedSessionState.ready);
    expect(ready.done(at(0)).index, 0);
    expect(ready.tick(at(50)).index, 0);
    final finished = ready.start(at(0)).finish(at(1));
    expect(finished.start(at(2)).state, GuidedSessionState.finished);
    expect(finished.back(at(2)).state, GuidedSessionState.finished);
  });

  test('completedExercises needs every work step of the exercise', () {
    final s = GuidedSession.ready([
      reps(Exercise.deadBug, 6),
      reps(Exercise.deadBug, 6),
      reps(Exercise.catCow, 10),
    ]).start(at(0)).done(at(1)).skip(at(2)).done(at(3));
    expect(s.completedExercises, {Exercise.catCow});
  });

  test('step counters count only work steps', () {
    final s = session().start(at(0)).tick(at(10));
    expect(s.workStepCount, 3);
    expect(s.workStepNumber, 1);
    expect(s.next, isNotNull);
  });
}
