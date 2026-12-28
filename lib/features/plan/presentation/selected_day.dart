import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../domain/plan_date.dart';

part 'selected_day.g.dart';

/// The day the plan tab shows, or null for today. The week strip, the week
/// view and the month pick it.
///
/// Goes back to today when a new day starts, so opening the app in the
/// morning always shows the day that counts.
@riverpod
class SelectedDay extends _$SelectedDay {
  @override
  PlanDate? build() {
    ref.watch(nowProvider.select(startOfDay));
    return null;
  }

  /// Shows [day]. Selecting today follows the clock again.
  void select(PlanDate day) {
    final today = PlanDate.fromLocal(ref.read(nowProvider));
    state = day == today ? null : day;
  }

  void showToday() => state = null;
}
