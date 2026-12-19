import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../data/training_session_repository.dart';
import '../domain/training_session.dart';

part 'today_view_model.g.dart';

/// What the today view shows. Immutable.
final class TodayState {
  const TodayState({required this.date, required this.sessions});

  /// Midnight at the start of today.
  final DateTime date;
  final List<TrainingSession> sessions;

  /// Placeholder rule carried over from the first today view: Friday is
  /// the rest day. Replaced by the plan engine in EIS-11.
  bool get isRestDay => date.weekday == DateTime.friday;
}

/// ViewModel of the today view: the date and the sessions planned for it.
///
/// Rebuilds only when the calendar day changes, and moves to the next day
/// by itself at local midnight while the view stays open.
@riverpod
class TodayViewModel extends _$TodayViewModel {
  @override
  Future<TodayState> build() async {
    final date = ref.watch(nowProvider.select(startOfDay));

    final untilMidnight = nextMidnight(date).difference(ref.read(nowProvider));
    final midnight = Timer(untilMidnight, _reload);
    ref.onDispose(midnight.cancel);

    final sessions = await ref
        .watch(trainingSessionRepositoryProvider)
        .sessionsOn(date);
    return TodayState(date: date, sessions: sessions);
  }

  /// Reads the clock again and reloads the sessions, for example after a
  /// new session was added.
  Future<void> refresh() async {
    _reload();
    await future;
  }

  /// Reads the clock again and reloads only if the calendar day changed,
  /// for example when the app comes back to the foreground.
  ///
  /// Never throws: a failed load is already in [state] for the view to
  /// show, and callers such as the resume listener do not await this.
  Future<void> checkForNewDay() async {
    ref.invalidate(nowProvider);
    ref.read(nowProvider);
    try {
      await future;
    } on Object {
      // Shown through the error state; nothing more to do here.
    }
  }

  void _reload() {
    ref.invalidate(nowProvider);
    ref.invalidateSelf();
  }
}
