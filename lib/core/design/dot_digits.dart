/// Digits as a grid of 5 x 7, for pictures that draw a number from big dots.
abstract final class DotDigits {
  static const Map<String, List<String>> _rows = {
    '0': ['01110', '10001', '10001', '10001', '10001', '10001', '01110'],
    '1': ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
    '2': ['01110', '10001', '00001', '00110', '01000', '10000', '11111'],
    '3': ['01110', '10001', '00001', '00110', '00001', '10001', '01110'],
    '4': ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
    '5': ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
    '6': ['01110', '10000', '11110', '10001', '10001', '10001', '01110'],
    '7': ['11111', '00001', '00010', '00100', '01000', '01000', '01000'],
    '8': ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
    '9': ['01110', '10001', '10001', '01111', '00001', '00010', '01100'],
  };

  /// Columns of [c]: 5 for a digit, 1 for the decimal point.
  static int width(String c) => c == '.' ? 1 : 5;

  /// The lit dots of a digit or a decimal point, as row and column.
  static Iterable<(int, int)> dots(String c) sync* {
    if (c == '.') {
      yield (6, 0);
      return;
    }
    for (var row = 0; row < 7; row++) {
      for (var column = 0; column < 5; column++) {
        if (lit(c, row, column)) yield (row, column);
      }
    }
  }

  /// Whether the dot in [row] and [column] of [digit] is lit.
  static bool lit(String digit, int row, int column) =>
      _rows[digit]![row][column] == '1';
}
