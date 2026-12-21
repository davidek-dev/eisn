import '../../../core/design/icons.dart';

/// Skip glyphs of the guided session. Play and pause are `EisnGlyphs`.
abstract final class GuidedGlyphs {
  static const EisnIconData skipNext = EisnIconData(
    'skipNext',
    ['M5 5L14 12L5 19Z', 'M19 5L19 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
    matchTextDirection: true,
  );
  static const EisnIconData skipBack = EisnIconData(
    'skipBack',
    ['M19 5L10 12L19 19Z', 'M5 5L5 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
    matchTextDirection: true,
  );
}
