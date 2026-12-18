import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:eisn/core/design/dot_block.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

DotBlockGeometry _geometry(double width) => DotBlockGeometry(
  barWidth: width,
  barHeight: Sizes.navigationBar,
  itemCount: 5,
);

void main() {
  group('tokens', () {
    test('the block is a whole grid of dots, about 44 dp', () {
      expect(Sizes.navigationHighlight, 44);
      expect(
        Sizes.navigationDotPitch * Sizes.navigationDots,
        Sizes.navigationHighlight,
      );
    });

    test('pitch follows Doto: a tenth of the em at Space.xxl', () {
      expect(Sizes.navigationDotPitch, Space.xxl / 10);
    });

    test('dots cover about half the block', () {
      final coverage = math.pi * math.pow(Sizes.navigationDotFill, 2) / 4;
      expect(coverage, closeTo(0.5, 0.05));
    });
  });

  for (final width in [360.0, 412.0, 800.0]) {
    group('$width dp wide bar', () {
      final g = _geometry(width);

      test('has an even number of columns per item, close to the pitch', () {
        expect(g.columnsPerItem.isEven, isTrue);
        expect(g.columnsPerItem, greaterThanOrEqualTo(Sizes.navigationDots));
        expect(g.pitchX * g.columnsPerItem, moreOrLessEquals(width / 5));
        expect(
          g.pitchX,
          closeTo(Sizes.navigationDotPitch, Sizes.navigationDotPitch * 0.1),
        );
      });

      test('the resting block is centred on the item and fits the bar', () {
        for (var i = 0; i < 5; i++) {
          for (final dir in TextDirection.values) {
            final centre = g.centreX(i.toDouble(), dir);
            final block = g.block(centreX: centre);
            expect(block.center.dx, moreOrLessEquals(centre));
            expect(block.center.dy, moreOrLessEquals(Sizes.navigationBar / 2));
            expect(block.width, moreOrLessEquals(g.restSize.width));
            expect(block.height, Sizes.navigationHighlight);
            expect(block.left, greaterThanOrEqualTo(0));
            expect(block.right, lessThanOrEqualTo(width));
          }
        }
      });

      test('lights exactly an 8 x 8 grid of whole dots at rest', () {
        final block = g.block(centreX: g.centreX(2, TextDirection.ltr));
        final columns = g.columns(block);
        expect(columns, hasLength(Sizes.navigationDots));
        for (final c in columns) {
          expect(c.coverage, 1);
        }
        // Symmetric around the centre.
        expect(
          columns.first.x - block.left,
          moreOrLessEquals(block.right - columns.last.x),
        );
        expect(columns.first.x - block.left, moreOrLessEquals(g.pitchX / 2));
      });

      test('stretches toward the leading side and stays inside the bar', () {
        const stretch = Sizes.navigationHighlight * 0.4;
        for (var i = 0; i < 5; i++) {
          final centre = g.centreX(i.toDouble(), TextDirection.ltr);
          for (final leading in [-1.0, 1.0]) {
            final block = g.block(
              centreX: centre,
              stretch: stretch,
              leading: leading,
            );
            expect(block.left, greaterThanOrEqualTo(0));
            expect(block.right, lessThanOrEqualTo(width));
            final rest = g.block(centreX: centre);
            if (leading > 0) {
              expect(block.left, moreOrLessEquals(rest.left));
              expect(block.right, greaterThanOrEqualTo(rest.right));
            } else {
              expect(block.right, moreOrLessEquals(rest.right));
              expect(block.left, lessThanOrEqualTo(rest.left));
            }
          }
        }
      });

      test('partly covered edge columns get partial dots', () {
        final centre = g.centreX(1.27, TextDirection.ltr);
        final columns = g.columns(g.block(centreX: centre));
        final partial = columns.where((c) => c.coverage < 1).toList();
        expect(partial, isNotEmpty);
        for (final c in columns) {
          expect(c.coverage, greaterThan(0));
          expect(c.coverage, lessThanOrEqualTo(1));
        }
        // Total coverage still equals the block width in columns.
        final total = columns.fold<double>(0, (sum, c) => sum + c.coverage);
        expect(total * g.pitchX, moreOrLessEquals(g.restSize.width));
      });

      test('mirrors item centres in right-to-left layouts', () {
        expect(
          g.centreX(0, TextDirection.rtl),
          moreOrLessEquals(width - g.centreX(0, TextDirection.ltr)),
        );
        expect(
          g.centreX(4, TextDirection.rtl),
          lessThan(g.centreX(0, TextDirection.rtl)),
        );
      });
    });
  }

  group('DotBlockPainter', () {
    Future<(int lit, int total)> render(
      WidgetTester tester,
      DotBlockGeometry g,
      Rect block, {
      double? iconCentreX,
      Rect? region,
    }) async {
      const color = Color(0xFFFF0000);
      final painter = DotBlockPainter(
        geometry: g,
        block: block,
        icons: [if (iconCentreX != null) (x: iconCentreX, weight: 1.0)],
        color: color,
      );
      final recorder = ui.PictureRecorder();
      final size = block.size;
      painter.paint(Canvas(recorder), size);
      final picture = recorder.endRecording();
      return (await tester.runAsync(() async {
        // Render at 4x for a fair area estimate of round dots.
        const scale = 4.0;
        final upRecorder = ui.PictureRecorder();
        Canvas(upRecorder)
          ..scale(scale)
          ..drawPicture(picture);
        final image = await upRecorder.endRecording().toImage(
          (size.width * scale).ceil(),
          (size.height * scale).ceil(),
        );
        final bytes = (await image.toByteData())!;
        final area = region ?? Offset.zero & size;
        var lit = 0;
        var total = 0;
        for (var y = 0; y < image.height; y++) {
          for (var x = 0; x < image.width; x++) {
            if (!area.contains(Offset(x / scale, y / scale))) continue;
            total++;
            // Alpha above half.
            if (bytes.getUint8((y * image.width + x) * 4 + 3) > 127) lit++;
          }
        }
        return (lit, total);
      }))!;
    }

    testWidgets('full dots cover about half of the block', (tester) async {
      final g = _geometry(412);
      final block = g.block(centreX: g.centreX(0, TextDirection.ltr));
      // No icon: every dot at full size.
      final (lit, total) = await render(tester, g, block);
      expect(lit / total, closeTo(0.5, 0.06));
    });

    testWidgets('shrinks the dots under the icon, keeps the edge full', (
      tester,
    ) async {
      final g = _geometry(412);
      final centre = g.centreX(0, TextDirection.ltr);
      final block = g.block(centreX: centre);
      const icon = Sizes.navigationIcon;
      final inner = Rect.fromCenter(
        center: block.size.center(Offset.zero),
        width: icon,
        height: icon,
      );
      final edge = Offset.zero & Size(block.width, g.pitchY);
      final (innerLit, innerTotal) = await render(
        tester,
        g,
        block,
        iconCentreX: centre,
        region: inner,
      );
      final (edgeLit, edgeTotal) = await render(
        tester,
        g,
        block,
        iconCentreX: centre,
        region: edge,
      );
      final (freeLit, freeTotal) = await render(
        tester,
        g,
        block,
        region: inner,
      );
      // Half the diameter is a quarter of the area.
      expect(innerLit / innerTotal, lessThan(0.25));
      // Without an icon there, the same dots are full.
      expect(freeLit / freeTotal, greaterThan(0.4));
      expect(edgeLit / edgeTotal, closeTo(0.5, 0.1));
    });

    test('repaints only when the block, icon or colour changes', () {
      final g = _geometry(412);
      final block = g.block(centreX: g.centreX(0, TextDirection.ltr));
      final a = DotBlockPainter(
        geometry: g,
        block: block,
        icons: [(x: block.center.dx, weight: 1.0)],
        color: const Color(0xFFFF0000),
      );
      final same = DotBlockPainter(
        geometry: g,
        block: block,
        icons: [(x: block.center.dx, weight: 1.0)],
        color: const Color(0xFFFF0000),
      );
      final moved = DotBlockPainter(
        geometry: g,
        block: block.shift(const Offset(1, 0)),
        icons: [(x: block.center.dx + 1, weight: 1.0)],
        color: const Color(0xFFFF0000),
      );
      expect(a.shouldRepaint(same), isFalse);
      expect(a.shouldRepaint(moved), isTrue);
    });
  });
}
