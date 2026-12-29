import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the rule in `.claude/rules/ui.md`: secondary and tertiary are
/// graphics only, never text. The light tertiary is 1.37:1 against the
/// text colour, so it reads as text wherever it appears.
///
/// Any use outside the design tokens and the theme fails here. When the
/// first chart or progress graphic needs a role colour, check it is not
/// text or a labelled fill, then add the file to [reviewed].
void main() {
  const definedIn = {
    'lib/core/design/tokens.dart',
    'lib/core/design/theme.dart',
    'lib/core/design/palette.dart',
    // Mixes every shade of the redesign from the roles.
    'lib/core/design/ink.dart',
  };

  /// Files checked by hand to use the role colours for graphics only.
  const reviewed = <String>{
    // Dots with a caption beside them, no text on the fill.
    'lib/features/settings/presentation/palette_swatches.dart',
    'lib/features/settings/presentation/theme_preview.dart',
    // Thin progress bars of the finished blocks, no text on them.
    'lib/core/widgets/live/live_timing_ring.dart',
    // Dots, rings and ticks under a calendar day. The shape carries the
    // meaning and screen readers get it as text.
    'lib/features/plan/presentation/week_days_row.dart',
    // Dots and rings in pictures; text beside them is neutral.
    'lib/features/home/presentation/home_panels.dart',
    'lib/features/home/presentation/home_screen.dart',
    'lib/features/home/presentation/home_week.dart',
    'lib/features/strength/presentation/strength_screen.dart',
  };

  final roleColor = RegExp(
    r'\.(secondary|tertiary|onSecondary|onTertiary)\b'
    r'|EisnColors\.\w*(Secondary|Tertiary)\b',
  );

  test('secondary and tertiary are used only in reviewed files', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('.g.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (definedIn.contains(path) || reviewed.contains(path)) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (roleColor.hasMatch(lines[i])) offenders.add('$path:${i + 1}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Secondary and tertiary are graphics only (.claude/rules/ui.md). '
          'Check these uses, then add the file to `reviewed`.',
    );
  });
}
