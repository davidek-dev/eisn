import 'package:eisn/features/run/domain/active_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 12, 21, 7);
  DateTime at(int s) => t0.add(Duration(seconds: s));

  test('a stopped clock has no active time and stays at zero', () {
    const clock = ActiveClock.stopped();
    expect(clock.isRunning, isFalse);
    expect(clock.elapsed(at(30)), Duration.zero);
  });

  test('counts only the time between resume and pause', () {
    final clock = const ActiveClock.stopped()
        .resume(at(0))
        .pause(at(10))
        .resume(at(100));
    expect(clock.isRunning, isTrue);
    expect(clock.elapsed(at(105)), const Duration(seconds: 15));
    expect(clock.pause(at(105)).elapsed(at(500)), const Duration(seconds: 15));
  });

  test('resume while running and pause while stopped change nothing', () {
    final running = const ActiveClock.stopped().resume(at(0));
    expect(running.resume(at(5)).elapsed(at(8)), const Duration(seconds: 8));
    const stopped = ActiveClock.stopped();
    expect(stopped.pause(at(5)).elapsed(at(9)), Duration.zero);
  });

  test('a time before the last resume never runs the clock backwards', () {
    final clock = const ActiveClock.stopped().resume(at(10));
    expect(clock.elapsed(at(5)), Duration.zero);
  });

  test('seek sets the active time and keeps running or stopped', () {
    final running = const ActiveClock.stopped().resume(at(0));
    final jumped = running.seek(const Duration(seconds: 60), at(20));
    expect(jumped.isRunning, isTrue);
    expect(jumped.elapsed(at(25)), const Duration(seconds: 65));
    final paused = running
        .pause(at(20))
        .seek(const Duration(seconds: 7), at(30));
    expect(paused.isRunning, isFalse);
    expect(paused.elapsed(at(99)), const Duration(seconds: 7));
  });
}
