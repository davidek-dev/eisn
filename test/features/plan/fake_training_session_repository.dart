import 'dart:async';

import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';

/// In-memory stand-in for widget tests, so they never open a real database.
class FakeTrainingSessionRepository implements TrainingSessionRepository {
  FakeTrainingSessionRepository({this.sessions = const [], this.error});

  /// What the next load returns. Tests may swap it between loads.
  List<TrainingSession> sessions;
  final Object? error;

  /// When set, loads wait until it completes, so tests can see the screen
  /// in the middle of a reload.
  Completer<void>? gate;

  @override
  Future<List<TrainingSession>> sessionsOn(DateTime day) async {
    if (gate case final gate?) await gate.future;
    if (error case final error?) throw error;
    return sessions;
  }

  @override
  Future<int> add({
    required DateTime scheduledAt,
    required SessionKind kind,
    required String title,
    int? plannedMinutes,
  }) => throw UnimplementedError();
}
