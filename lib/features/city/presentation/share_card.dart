import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../domain/clay_card.dart';
import 'share_facts.dart';

/// The words on a shared picture. Drawn the same way on the screen and in
/// the shared file, so both look alike.
final class ShareWords {
  const ShareWords({required this.km, required this.pace, required this.map});

  final String km;
  final String pace;

  /// Where the map comes from, required on every picture.
  final String map;
}

/// Paints the city, and the words above it.
class ShareCardPainter extends CustomPainter {
  const ShareCardPainter({
    required this.facts,
    required this.words,
    required this.frame,
    required this.ink,
    required this.ground,
    this.city,
    this.fontFamily,
  });

  final ShareFacts facts;
  final ShareWords words;
  final ShareFrame frame;
  final Color ink;
  final Color ground;

  /// Null while the first picture is not there yet.
  final ui.Image? city;

  /// The font of the page; null for that of the phone.
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    if (city case final city?) {
      canvas.drawImageRect(
        city,
        Offset.zero & Size(city.width.toDouble(), city.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    canvas
      ..save()
      ..scale(size.width / _width);
    const toHere = _width / ShareLayout.width;
    final bottom = size.height / size.width * _width;
    final near = frame == ShareFrame.near;
    if (!near) _say(canvas, 'eisn.', 28, const Offset(26, 22));
    _say(
      canvas,
      words.km,
      22,
      Offset(
        ShareLayout.digitsOf(facts.km).end * toHere + 8,
        ShareLayout.digitsBottom * toHere - 20,
      ),
    );
    final time = _say(canvas, facts.time, 20, const Offset(36, 588));
    _say(canvas, words.pace, 20, Offset(36 + time + 28, 588));
    final small = ink.withValues(alpha: 0.75);
    if (near) {
      _say(canvas, 'eisn.', 13, Offset(36, bottom - 42), color: small);
    }
    _say(
      canvas,
      words.map,
      11,
      Offset(_width - 34, bottom - 40),
      color: small,
      toEnd: true,
    );
    canvas.restore();
  }

  static const _width = 390.0;

  /// Writes [text] and returns its width.
  double _say(
    Canvas canvas,
    String text,
    double size,
    Offset at, {
    Color? color,
    bool toEnd = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: FontWeight.w300,
          height: 1.2,
          color: color ?? ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, toEnd ? at.translate(-painter.width, 0) : at);
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// The finished file: a phone story, 1080 x 1920.
  Future<Uint8List> toPng() async {
    const size = Size(1080, 1920);
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(1080, 1920);
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  @override
  bool shouldRepaint(ShareCardPainter old) =>
      old.city != city ||
      old.ink != ink ||
      old.ground != ground ||
      old.frame != frame ||
      old.facts != facts;
}
