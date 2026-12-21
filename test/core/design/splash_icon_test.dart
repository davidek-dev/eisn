import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:eisn/core/design/splash_icon.dart';
import 'package:eisn/core/design/startup_dots.dart';
import 'package:eisn/core/design/startup_mark.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _tolerance = 0.002;

String _xml(String path) => File(path).readAsStringSync();

List<double> _numbers(String s) => RegExp(
  r'-?\d+(?:\.\d+)?',
).allMatches(s).map((m) => double.parse(m[0]!)).toList();

/// The `pathData` of the n-th `<path>` in splash_icon.xml.
String _pathData(int n) => RegExp(r'android:pathData="([^"]+)"')
    .allMatches(_xml('android/app/src/main/res/drawable/splash_icon.xml'))
    .elementAt(n)[1]!;

String _splashIcon() =>
    _xml('android/app/src/main/res/drawable/splash_icon.xml');

void main() {
  group('SplashIcon matches splash_icon.xml', () {
    test('viewport and stroke', () {
      final xml = _splashIcon();
      expect(
        xml,
        contains('android:viewportWidth="${SplashIcon.viewport.toInt()}"'),
      );
      expect(xml, contains('android:strokeWidth="${SplashIcon.stroke}"'));
    });

    test('bowl: arc radii, start and terminal', () {
      // M63.731,54 A13.078,13.88 0 1,0 62.821,59.087
      final n = _numbers(_pathData(0));
      final (startX, startY) = (n[0], n[1]);
      final (rx, ry) = (n[2], n[3]);
      final (endX, endY) = (n[n.length - 2], n[n.length - 1]);

      expect(rx, closeTo(SplashIcon.bowlRadiusX, _tolerance));
      expect(ry, closeTo(SplashIcon.bowlRadiusY, _tolerance));
      expect(startX, closeTo(SplashIcon.bowlCentre.dx + rx, _tolerance));
      expect(startY, closeTo(SplashIcon.bowlCentre.dy, _tolerance));
      const t = SplashIcon.terminalRadians;
      expect(
        endX,
        closeTo(SplashIcon.bowlCentre.dx + rx * math.cos(t), _tolerance),
      );
      expect(
        endY,
        closeTo(SplashIcon.bowlCentre.dy + ry * math.sin(t), _tolerance),
      );
    });

    test('crossbar rectangle', () {
      // M37.575,53.241 H64.491 V54.759 H37.575 Z
      final n = _numbers(_pathData(1));
      expect(n[0], closeTo(SplashIcon.bar.left, _tolerance));
      expect(n[1], closeTo(SplashIcon.bar.top, _tolerance));
      expect(n[2], closeTo(SplashIcon.bar.right, _tolerance));
      expect(n[3], closeTo(SplashIcon.bar.bottom, _tolerance));
    });

    test('coral dot', () {
      // M67.528,66.6 A1.828,1.828 0 1,0 71.184,66.6 ...
      final n = _numbers(_pathData(2));
      final radius = n[2];
      expect(radius, closeTo(SplashIcon.dotRadius, _tolerance));
      expect(n[0] + radius, closeTo(SplashIcon.dotCentre.dx, _tolerance));
      expect(n[1], closeTo(SplashIcon.dotCentre.dy, _tolerance));
    });

    test('splash colours are the design tokens, in both modes', () {
      String hex(Color c) =>
          '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
              .toUpperCase();
      final light = _xml('android/app/src/main/res/values/colors.xml');
      final dark = _xml('android/app/src/main/res/values-night/colors.xml');
      for (final (xml, bg, fg, accent) in [
        (
          light,
          EisnColors.lightBackground,
          EisnColors.lightForeground,
          EisnColors.lightAccent,
        ),
        (
          dark,
          EisnColors.darkBackground,
          EisnColors.darkForeground,
          EisnColors.darkAccent,
        ),
      ]) {
        expect(xml, contains('"splash_background">${hex(bg)}<'));
        expect(xml, contains('"splash_foreground">${hex(fg)}<'));
        expect(xml, contains('"splash_accent">${hex(accent)}<'));
      }
    });

    test('Android draws the icon at 288 dp, like the legacy splash', () {
      expect(
        _xml('android/app/src/main/res/drawable/launch_background.xml'),
        contains('android:width="${SplashIcon.iconSize.toInt()}dp"'),
      );
    });
  });

  testWidgets('the first frame of the animation is the splash e. exactly', (
    tester,
  ) async {
    const size = ui.Size(400, 800);
    const fg = Color(0xFFF2F2F0);
    const accent = Color(0xFFF58E84);
    const bg = Color(0xFF0A0A0B);

    final layout = StartupLayout.of(const TextStyle(fontSize: 63.5));
    final painter = StartupMarkPainter(
      intro: const AlwaysStoppedAnimation(0),
      loader: const AlwaysStoppedAnimation(0),
      loaderMix: const AlwaysStoppedAnimation(0),
      layout: layout,
      dots: StartupDots.build(haloRadius: 76),
      foreground: fg,
      accent: accent,
    );

    // Reference: the XML path data drawn the way Android draws it, with
    // SVG arc semantics, at 288 dp in the centre of the screen.
    ui.Picture reference() {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawColor(bg, BlendMode.src);
      c.translate(size.width / 2, size.height / 2);
      c.scale(SplashIcon.scale);
      c.translate(-SplashIcon.viewport / 2, -SplashIcon.viewport / 2);
      final b = _numbers(_pathData(0));
      final bowl = Path()
        ..moveTo(b[0], b[1])
        ..arcToPoint(
          Offset(b[b.length - 2], b[b.length - 1]),
          radius: Radius.elliptical(b[2], b[3]),
          largeArc: true,
          clockwise: false,
        );
      c.drawPath(
        bowl,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = SplashIcon.stroke
          ..color = fg,
      );
      final r = _numbers(_pathData(1));
      c.drawRect(Rect.fromLTRB(r[0], r[1], r[2], r[3]), Paint()..color = fg);
      final d = _numbers(_pathData(2));
      c.drawCircle(Offset(d[0] + d[2], d[1]), d[2], Paint()..color = accent);
      return rec.endRecording();
    }

    ui.Picture actual() {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawColor(bg, BlendMode.src);
      painter.paint(c, size);
      return rec.endRecording();
    }

    Future<List<int>> pixels(ui.Picture p) async {
      final image = await p.toImage(size.width.toInt(), size.height.toInt());
      final data = await image.toByteData();
      return data!.buffer.asUint8List();
    }

    final expected = (await tester.runAsync(() => pixels(reference())))!;
    final got = (await tester.runAsync(() => pixels(actual())))!;
    // Same shapes, same colours, same place: no pixel may differ.
    var off = 0;
    for (var i = 0; i < expected.length; i += 4) {
      var worst = 0;
      for (var c = 0; c < 4; c++) {
        worst = math.max(worst, (expected[i + c] - got[i + c]).abs());
      }
      if (worst > 24) {
        off++;
      }
    }
    expect(off, 0);
  });
}
