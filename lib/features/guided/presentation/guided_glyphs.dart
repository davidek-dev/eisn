import '../../../core/design/icons.dart';

/// Transport glyphs for the guided session controls, drawn like the other
/// control glyphs in `EisnGlyphs` (24 x 24, stroke 1.5).
abstract final class GuidedGlyphs {
  static const EisnIconData play = EisnIconData(
    'play',
    ['M8 5L19 12L8 19Z'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
    matchTextDirection: true,
  );
  static const EisnIconData pause = EisnIconData(
    'pause',
    ['M9 5L9 19M15 5L15 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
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
