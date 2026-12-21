import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contrast.dart';

void main() {
  test('every signal colour keeps 3:1 on background and surface', () {
    for (final (brightness, background, surface) in [
      (Brightness.dark, EisnColors.darkBackground, EisnColors.darkSurface),
      (Brightness.light, EisnColors.lightBackground, EisnColors.lightSurface),
    ]) {
      for (final level in EisnSignalLevel.values) {
        final color = EisnSignal.of(brightness, level);
        expect(
          contrast(color, background),
          greaterThanOrEqualTo(3),
          reason: '$level $brightness on background',
        );
        expect(
          contrast(color, surface),
          greaterThanOrEqualTo(3),
          reason: '$level $brightness on surface',
        );
      }
    }
  });

  test('the three levels are distinct in each mode', () {
    for (final brightness in Brightness.values) {
      final colors = {
        for (final level in EisnSignalLevel.values)
          EisnSignal.of(brightness, level),
      };
      expect(colors, hasLength(3));
    }
  });
}
