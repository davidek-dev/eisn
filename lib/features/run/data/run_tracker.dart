import 'dart:async';

import '../domain/position_fix.dart';
import '../domain/run_draft.dart';
import '../domain/run_interval_plan.dart';
import '../domain/run_session.dart';
import 'run_repository.dart';

/// Runs one [RunSession] on live position fixes: connects the platform
/// source to the session core, ticks the clock and stores the finished run.
/// The live run screen (EIS-102) and the cues (EIS-86) build on it.
///
/// Clock contract (EIS-85): a fix enters the session with its own
/// timestamp as `now`, and ticks use [clock]. Both are wall-clock time. A
/// fix whose timestamp is more than [maxClockSkew] away from [clock] is a
/// stale cached fix or comes from a wrong clock; it is dropped, so the
/// session never sees two clocks that disagree.
class RunTracker {
  RunTracker({
    required PositionSource source,
    required RunRepository repository,
    IntervalPlan? plan,
    DateTime Function() clock = DateTime.now,
    this.maxClockSkew = const Duration(seconds: 30),
    this.tickEvery = const Duration(seconds: 1),
    this.saveEvery = const Duration(seconds: 5),
  }) : _source = source,
       _repository = repository,
       _clock = clock,
       _session = RunSession.idle(plan: plan);

  final PositionSource _source;
  final RunRepository _repository;
  final DateTime Function() _clock;
  final Duration maxClockSkew;
  final Duration tickEvery;

  /// How often the running recording is written to the device, so at most
  /// this much of a run is lost when the app is closed.
  final Duration saveEvery;

  DateTime? _savedAt;
  int _savedPoints = 0;
  int _savedParts = 0;
  Future<void> _writes = Future.value();

  RunSession _session;
  StreamSubscription<PositionFix>? _subscription;
  Timer? _timer;
  Object? _error;
  final _controller = StreamController<RunSession>.broadcast();

  RunSession get session => _session;

  /// The tracker's wall clock. The live screen reads it for every display
  /// update, so the screen and the session never use two clocks.
  DateTime get now => _clock();

  /// Emits the session after every change, including events of the last
  /// transition in [RunSession.events].
  Stream<RunSession> get sessions => _controller.stream;

  /// The last error of the position stream (location switched off,
  /// permission revoked), or null. The error carries no coordinates.
  Object? get error => _error;

  /// Starts listening for fixes, which starts the foreground service, and
  /// starts the session. Call it while the app is in the foreground and
  /// location access is granted.
  void start() {
    if (_session.state != RunSessionState.idle) return;
    _subscription = _source.fixes.listen(_onFix, onError: _onError);
    _timer = Timer.periodic(tickEvery, (_) => _emit(_session.tick(_clock())));
    _write(_repository.clearDraft);
    _emit(_session.start(_clock()));
  }

  void pause() => _emit(_session.pause(_clock()));

  void resume() => _emit(_session.resume(_clock()));

  /// Finishes the session, stops the service and stores the run with its
  /// full route. Returns the run id, or null when no run was going.
  /// [trainingSessionId] links the run to a planned session.
  Future<int?> finish({int? trainingSessionId}) async {
    if (_session.state != RunSessionState.running &&
        _session.state != RunSessionState.paused) {
      return null;
    }
    _timer?.cancel();
    _timer = null;
    final sub = _subscription;
    _subscription = null;
    await sub?.cancel();
    _emit(_session.finish(_clock()));
    // The last part, in case storing the run fails.
    _saveDraft();
    await _writes;
    return _repository.saveFinished(
      _session,
      trainingSessionId: trainingSessionId,
    );
  }

  /// Stops the service and the timer without storing anything. Call it when
  /// the screen goes away.
  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
    final sub = _subscription;
    _subscription = null;
    await sub?.cancel();
    await _controller.close();
  }

  void _onFix(PositionFix fix) {
    if (_clock().difference(fix.time).abs() > maxClockSkew) return;
    _error = null;
    _emit(_session.addFix(fix, fix.time));
  }

  void _onError(Object error) {
    _error = error;
    _emit(_session);
  }

  /// Queues a write. A failed one is ignored: the run itself goes on, and
  /// the next part carries the state again.
  void _write(Future<void> Function() write) {
    _writes = _writes.then((_) => write()).catchError((Object _) {});
  }

  void _saveDraft() {
    final session = _session;
    if (session.startedAt == null) return;
    final now = _clock();
    final seq = _savedParts++;
    final part = RunDraft.part(session, now, from: _savedPoints);
    _savedAt = now;
    _savedPoints = session.route.length;
    _write(() => _repository.saveDraftPart(seq, part));
  }

  void _emit(RunSession next) {
    _session = next;
    if (next.state == RunSessionState.running ||
        next.state == RunSessionState.paused) {
      final saved = _savedAt;
      if (saved == null || _clock().difference(saved) >= saveEvery) {
        _saveDraft();
      }
    }
    if (!_controller.isClosed) _controller.add(next);
  }
}
