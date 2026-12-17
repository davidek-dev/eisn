import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TypeScale', () {
    test('step 0 is the base size', () {
      expect(TypeScale.step(0), TypeScale.base);
    });

    test('neighbouring steps keep the golden ratio', () {
      for (var n = -2; n < 5; n++) {
        expect(
          TypeScale.step(n + 1) / TypeScale.step(n),
          closeTo(TypeScale.ratio, 1e-9),
        );
      }
    });
  });

  group('Space', () {
    test('follows the Fibonacci sequence', () {
      const steps = [
        Space.xxs,
        Space.xs,
        Space.s,
        Space.m,
        Space.l,
        Space.xl,
        Space.xxl,
        Space.xxxl,
      ];
      for (var i = 2; i < steps.length; i++) {
        expect(steps[i], steps[i - 1] + steps[i - 2]);
      }
    });
  });
}
