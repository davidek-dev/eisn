import 'package:eisn/features/plan/presentation/log_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseOptionalDecimal', () {
    test('treats an empty field as valid without a value', () {
      expect(parseOptionalDecimal(''), (value: null, isValid: true));
      expect(parseOptionalDecimal('  '), (value: null, isValid: true));
    });

    test('reads points and commas', () {
      expect(parseOptionalDecimal('7.5'), (value: 7.5, isValid: true));
      expect(parseOptionalDecimal(' 7,5 '), (value: 7.5, isValid: true));
    });

    test('rejects text and non-finite numbers', () {
      expect(parseOptionalDecimal('abc').isValid, isFalse);
      expect(parseOptionalDecimal('NaN').isValid, isFalse);
      expect(parseOptionalDecimal('Infinity').isValid, isFalse);
      expect(parseOptionalDecimal('1,2,3').isValid, isFalse);
    });
  });

  group('parseOptionalInt', () {
    test('treats an empty field as valid without a value', () {
      expect(parseOptionalInt(''), (value: null, isValid: true));
    });

    test('reads whole numbers only', () {
      expect(parseOptionalInt('39'), (value: 39, isValid: true));
      expect(parseOptionalInt('39.5').isValid, isFalse);
      expect(parseOptionalInt('x').isValid, isFalse);
    });
  });
}
