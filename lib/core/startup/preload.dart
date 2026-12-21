import 'dart:async';

/// One warm-up task of the startup gate: open the database, run the first
/// queries, load fonts and images, warm up providers of the first screen.
///
/// Features add theirs in
/// `lib/features/shell/presentation/startup_providers.dart`.
final class PreloadTask {
  const PreloadTask(this.name, this.run);

  /// Shown in reports and logs.
  final String name;
  final Future<void> Function() run;
}

/// What the preload did. The app starts either way.
final class PreloadReport {
  const PreloadReport({this.failed = const {}, this.timedOut = const []});

  /// Tasks that threw, by name.
  final Map<String, Object> failed;

  /// Tasks still running when the timeout hit. They keep running; the
  /// first screen loads whatever is missing lazily.
  final List<String> timedOut;

  bool get isClean => failed.isEmpty && timedOut.isEmpty;

  /// One line naming each failed or timed-out task, for the debug log.
  String describe() => [
    for (final e in failed.entries) '${e.key} failed: ${e.value}',
    for (final name in timedOut) '$name timed out after $preloadTimeout',
  ].join('; ');
}

/// The longest the startup gate waits for the tasks. After this the app
/// opens anyway and the first screen fills in as data arrives, so a slow
/// task can never hang the launch.
const Duration preloadTimeout = Duration(seconds: 3);

/// Runs all [tasks] at the same time and completes when every one is done,
/// failed, or [timeout] has passed. Never throws.
Future<PreloadReport> runPreload(
  Iterable<PreloadTask> tasks, {
  Duration timeout = preloadTimeout,
}) async {
  final failed = <String, Object>{};
  final pending = <String>{};
  final runs = <Future<void>>[];
  for (final task in tasks) {
    pending.add(task.name);
    runs.add(
      Future.sync(task.run).then<void>(
        (_) => pending.remove(task.name),
        onError: (Object error) {
          pending.remove(task.name);
          failed[task.name] = error;
        },
      ),
    );
  }
  await Future.wait(runs).timeout(timeout, onTimeout: () => const []);
  return PreloadReport(failed: failed, timedOut: pending.toList());
}
