import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';

/// In-memory stand-in for widget tests, so they never open a real database.
class FakeTrainingSessionRepository implements TrainingSessionRepository {
  FakeTrainingSessionRepository({this.sessions = const [], this.error});

  final List<TrainingSession> sessions;
  final Object? error;

  @override
  Future<List<TrainingSession>> sessionsOn(DateTime day) async {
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
