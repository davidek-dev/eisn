import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/training_session_repository.dart';
import '../domain/training_session.dart';

part 'today_view_model.g.dart';

/// What the today view shows. Immutable.
final class TodayState {
  const TodayState({required this.date, required this.sessions});

  final DateTime date;
  final List<TrainingSession> sessions;

  /// Placeholder rule carried over from the first today view: Friday is
  /// the rest day. Replaced by the plan engine in EIS-11.
  bool get isRestDay => date.weekday == DateTime.friday;
}

/// ViewModel of the today view: the date and the sessions planned for it.
@riverpod
class TodayViewModel extends _$TodayViewModel {
  @override
  Future<TodayState> build() async {
    final date = ref.watch(nowProvider);
    final sessions = await ref
        .watch(trainingSessionRepositoryProvider)
        .sessionsOn(date);
    return TodayState(date: date, sessions: sessions);
  }

  /// Reloads the sessions, for example after a new session was added.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}
