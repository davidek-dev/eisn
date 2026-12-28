import 'icons.dart';

/// Small stroked glyphs for controls: check, close, arrows and status
/// marks. Drawn with [EisnIcon] like the section icons, in a 24 x 24
/// space.
abstract final class EisnGlyphs {
  static const String _circle =
      'M21 12C21 16.971 16.971 21 12 21C7.029 21 3 16.971 3 12'
      'C3 7.029 7.029 3 12 3C16.971 3 21 7.029 21 12Z';

  static const EisnIconData check = EisnIconData(
    'check',
    ['M5 12.5L9.5 17L19 7'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData close = EisnIconData(
    'close',
    ['M6 6L18 18M18 6L6 18'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData plus = EisnIconData(
    'plus',
    ['M12 5L12 19M5 12L19 12'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData minus = EisnIconData(
    'minus',
    ['M5 12L19 12'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData play = EisnIconData(
    'play',
    ['M8 5L19 12L8 19Z'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData pause = EisnIconData(
    'pause',
    ['M9 5L9 19M15 5L15 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData stop = EisnIconData(
    'stop',
    ['M6.5 6.5L17.5 6.5L17.5 17.5L6.5 17.5Z'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData chevronLeft = EisnIconData(
    'chevronLeft',
    ['M15 5L8 12L15 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
    matchTextDirection: true,
  );
  static const EisnIconData stepBack = EisnIconData(
    'stepBack',
    ['M18 5L9 12L18 19Z', 'M6 5L6 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData stepForward = EisnIconData(
    'stepForward',
    ['M6 5L15 12L6 19Z', 'M18 5L18 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData chevronRight = EisnIconData(
    'chevronRight',
    ['M9 5L16 12L9 19'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
    matchTextDirection: true,
  );
  static const EisnIconData arrowUp = EisnIconData(
    'arrowUp',
    ['M12 19L12 5M6 11L12 5L18 11'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData arrowDown = EisnIconData(
    'arrowDown',
    ['M12 5L12 19M6 13L12 19L18 13'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData search = EisnIconData(
    'search',
    [
      'M17 11C17 14.314 14.314 17 11 17C7.686 17 5 14.314 5 11'
          'C5 7.686 7.686 5 11 5C14.314 5 17 7.686 17 11Z',
      'M15.5 15.5L20 20',
    ],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData info = EisnIconData(
    'info',
    [_circle, 'M12 11L12 16', 'M12 8L12 8.1'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData alert = EisnIconData(
    'alert',
    ['M12 4L21 19L3 19Z', 'M12 10L12 14', 'M12 16.5L12 16.6'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
  static const EisnIconData error = EisnIconData(
    'error',
    [_circle, 'M12 7.5L12 13', 'M12 16L12 16.1'],
    style: EisnIconStyle.stroke,
    strokeWidth: 1.5,
  );
}
