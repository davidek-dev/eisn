import 'dart:async';

import 'package:eisn/core/startup/preload.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('completes with a clean report when there are no tasks', () async {
    final report = await runPreload(const []);
    expect(report.isClean, isTrue);
  });

  test('waits for every task', () async {
    final a = Completer<void>();
    final b = Completer<void>();
    var done = false;
    final run = runPreload([
      PreloadTask('a', () => a.future),
      PreloadTask('b', () => b.future),
    ]).then((_) => done = true);

    a.complete();
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse);
    b.complete();
    await run;
    expect(done, isTrue);
  });

  test('starts all tasks at once', () async {
    final started = <String>[];
    final gate = Completer<void>();
    final run = runPreload([
      PreloadTask('a', () {
        started.add('a');
        return gate.future;
      }),
      PreloadTask('b', () {
        started.add('b');
        return gate.future;
      }),
    ]);
    expect(started, ['a', 'b']);
    gate.complete();
    await run;
  });

  test('reports a failing task and still runs the others', () async {
    var ran = false;
    final report = await runPreload([
      PreloadTask('bad', () async => throw StateError('boom')),
      PreloadTask('sync-bad', () => throw StateError('sync')),
      PreloadTask('good', () async => ran = true),
    ]);
    expect(ran, isTrue);
    expect(report.failed.keys, unorderedEquals(['bad', 'sync-bad']));
    expect(report.timedOut, isEmpty);
    expect(report.isClean, isFalse);
  });

  test('gives up on a slow task after the timeout', () async {
    final never = Completer<void>();
    final report = await runPreload([
      PreloadTask('slow', () => never.future),
      PreloadTask('fast', () async {}),
    ], timeout: const Duration(milliseconds: 20));
    expect(report.timedOut, ['slow']);
    expect(report.failed, isEmpty);
  });
}
