import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the one documented exception to the three colour roles: the pain
/// traffic light. `EisnSignal` may be used only where it is defined and in
/// the pain indicator, which always writes the level as text
/// (`docs/design/signal-colours.md`).
void main() {
  const allowed = {
    'lib/core/design/tokens.dart',
    'lib/core/design/components/eisn_pain_indicator.dart',
  };

  test('signal colours are used only by the pain indicator', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (allowed.contains(path)) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (RegExp(r'EisnSignal\b').hasMatch(lines[i])) {
          offenders.add('$path:${i + 1}');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Signal colours are only for the pain indicator '
          '(.claude/rules/ui.md). Use an accent or neutral colour instead.',
    );
  });
}
