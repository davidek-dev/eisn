import 'dart:math' as math;
import 'dart:typed_data';

/// The three looks of a shared picture. Light clay is the default.
enum ClayStyle { clay, night, accent }

/// Colours and light of the clay city, from the theme of the app. Colours
/// are 0xRRGGBB; the light is reckoned with linear ones.
final class ClayLook {
  const ClayLook._({
    required this.materials,
    required this.sun,
    required this.sky,
    required this.sunColor,
    required this.skyColor,
    required this.glow,
    required this.shine,
    required this.shadow,
    required this.ink,
  });

  /// [accent] is the accent of the dark theme, [strong] the one that is
  /// readable on a light ground, [calm] the colour of the routine.
  factory ClayLook.of(
    ClayStyle style, {
    required int accent,
    required int strong,
    required int calm,
  }) => switch (style) {
    ClayStyle.clay => ClayLook._(
      materials: [
        0xe4dccf, 0xd2c8b9, 0xa9b8a0, 0x7fa3ad, 0xefe7da, 0x6f9482, //
        strong, 0xe9e1d5, 0xcbbba9, _mix(calm, 0x4d6a5e, 0.35), 0x2b2825,
      ],
      sun: 0.95,
      sky: 0.62,
      sunColor: 0xfff1df,
      skyColor: 0xdfe8ff,
      glow: 1.6,
      shine: 0.15,
      shadow: 0.85,
      ink: 0x1c1a18,
    ),
    ClayStyle.night => ClayLook._(
      materials: [
        0x2c2c30, 0x1d1d21, 0x26332f, 0x15303a, 0x4b4b52, 0x3b6156, //
        accent, 0x0a0a0b, _mix(accent, 0x0a0a0b, 0.6), calm, 0xf2f2f0,
      ],
      sun: 1.55,
      sky: 0.95,
      sunColor: 0xffe9df,
      skyColor: 0xcfd8ff,
      glow: 8,
      shine: 0.62,
      shadow: 0.5,
      ink: 0xf2f2f0,
    ),
    ClayStyle.accent => ClayLook._(
      materials: [
        _mix(accent, 0, 0.02), _mix(accent, 0, 0.10), _mix(accent, 0, 0.05), //
        _mix(accent, 0, 0.18), _mix(accent, 0xffffff, 0.12), //
        _mix(accent, 0, 0.08), 0x16100f, accent, _mix(accent, 0, 0.15), //
        _mix(accent, 0, 0.31), 0x16100f,
      ],
      sun: 0.86,
      sky: 0.60,
      sunColor: 0xfff0ea,
      skyColor: 0xffdcd8,
      glow: 0,
      shine: 0,
      shadow: 0.85,
      ink: 0x16100f,
    ),
  };

  /// One colour per material, see `Clay`.
  final List<int> materials;
  final double sun;
  final double sky;
  final int sunColor;
  final int skyColor;

  /// How much the route lights up its surroundings, and itself.
  final double glow;
  final double shine;

  /// How dark shadows on the empty ground are.
  final double shadow;

  /// Colour of the text on the picture.
  final int ink;

  int get ground => materials[7];

  static int _mix(int a, int b, double part) {
    int channel(int shift) {
      final x = (a >> shift) & 0xff, y = (b >> shift) & 0xff;
      return (x + (y - x) * part).round() << shift;
    }

    return channel(16) | channel(8) | channel(0);
  }

  /// [rgb] as light, 0 to 1 each.
  static Float64List linear(int rgb) => Float64List.fromList([
    for (final shift in const [16, 8, 0])
      math.pow(((rgb >> shift) & 0xff) / 255, 2.2).toDouble(),
  ]);
}
