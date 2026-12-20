import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SessionKind.parse', () {
    test('reads every stored name back', () {
      for (final kind in SessionKind.values) {
        expect(SessionKind.parse(kind.name), kind);
      }
    });

    test('rejects unknown names', () {
      expect(() => SessionKind.parse('yoga'), throwsArgumentError);
    });
  });

  group('TrainingSession', () {
    final base = TrainingSession(
      id: 1,
      scheduledAt: DateTime(2026, 12, 18, 7),
      kind: SessionKind.run,
      title: 'easy run',
      plannedMinutes: 40,
    );

    test('is open until completedAt is set', () {
      expect(base.isCompleted, isFalse);
      final done = TrainingSession(
        id: 1,
        scheduledAt: base.scheduledAt,
        kind: base.kind,
        title: base.title,
        plannedMinutes: 40,
        completedAt: DateTime(2026, 12, 18, 8),
      );
      expect(done.isCompleted, isTrue);
    });

    test('compares by value', () {
      final same = TrainingSession(
        id: 1,
        scheduledAt: DateTime(2026, 12, 18, 7),
        kind: SessionKind.run,
        title: 'easy run',
        plannedMinutes: 40,
      );
      expect(same, base);
      expect(same.hashCode, base.hashCode);
    });
  });
}
