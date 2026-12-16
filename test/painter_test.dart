/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */
@Tags(['golden'])
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

void main() {
  testWidgets('QrPainter generates correct image', (tester) async {
    final painter = QrPainter(
      data: 'The painter is this thing',
      version: QrVersions.auto,
      gapless: true,
      errorCorrectionLevel: QrErrorCorrectLevel.L,
    );
    ByteData? imageData;
    await tester.runAsync(() async {
      imageData = await painter.toImageData(600.0);
    });
    final imageBytes = imageData!.buffer.asUint8List();
    final Widget widget = Center(
      child: RepaintBoundary(
        child: SizedBox(
          width: 600,
          height: 600,
          child: Image.memory(imageBytes),
        ),
      ),
    );
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RepaintBoundary),
      matchesGoldenFile('./.golden/qr_painter_golden.png'),
    );
  });

  group('padding and background', () {
    // Returns the pixels of a painter drawn on a [size] square.
    Future<Uint8List> pixels(WidgetTester tester, QrPainter painter) async {
      late Uint8List bytes;
      await tester.runAsync(() async {
        final image = await painter.toImage(200);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        bytes = data!.buffer.asUint8List();
      });
      return bytes;
    }

    int alpha(Uint8List rgba, int x, int y) => rgba[(y * 200 + x) * 4 + 3];

    QrPainter painter({double padding = 0, Color? backgroundColor}) =>
        QrPainter(
          data: 'padding',
          version: QrVersions.auto,
          gapless: true,
          padding: padding,
          backgroundColor: backgroundColor,
        );

    testWidgets('without padding the code reaches the edges', (tester) async {
      final rgba = await pixels(tester, painter());
      // The top left corner of the top left eye is dark.
      expect(alpha(rgba, 0, 0), 255);
      expect(alpha(rgba, 199, 0), 255);
      expect(alpha(rgba, 0, 199), 255);
    });

    testWidgets('padding leaves a transparent margin', (tester) async {
      final rgba = await pixels(tester, painter(padding: 20));
      for (var i = 0; i < 200; i++) {
        for (var edge = 0; edge < 20; edge++) {
          expect(alpha(rgba, i, edge), 0, reason: 'top margin at $i, $edge');
          expect(alpha(rgba, i, 199 - edge), 0, reason: 'bottom margin');
          expect(alpha(rgba, edge, i), 0, reason: 'left margin');
          expect(alpha(rgba, 199 - edge, i), 0, reason: 'right margin');
        }
      }
      // The eyes start right after the margin.
      expect(alpha(rgba, 20, 20), 255);
      expect(alpha(rgba, 179, 20), 255);
      expect(alpha(rgba, 20, 179), 255);
    });

    testWidgets('padding does not change the canvas of the next painter', (
      tester,
    ) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final before = canvas.getSaveCount();
      painter(padding: 10).paint(canvas, const Size(100, 100));
      expect(canvas.getSaveCount(), before);
      recorder.endRecording().dispose();
    });

    testWidgets('backgroundColor fills the whole area, margin included', (
      tester,
    ) async {
      const color = Color(0xFFFF0000);
      final rgba = await pixels(
        tester,
        painter(padding: 20, backgroundColor: color),
      );
      for (final (x, y) in [(0, 0), (199, 199), (10, 100), (100, 190)]) {
        final i = (y * 200 + x) * 4;
        expect(rgba.sublist(i, i + 4), [255, 0, 0, 255], reason: '$x, $y');
      }
    });

    testWidgets('QrPainter.withQr can have a background', (tester) async {
      final qr = QrValidator.validate(data: 'withQr').qrCode!;
      final rgba = await pixels(
        tester,
        QrPainter.withQr(
          qr: qr,
          backgroundColor: const Color(0xFFFFFFFF),
          padding: 10,
        ),
      );
      expect(rgba.sublist(0, 4), [255, 255, 255, 255]);
    });

    testWidgets('a padding that takes the whole area paints nothing', (
      tester,
    ) async {
      final rgba = await pixels(tester, painter(padding: 100));
      expect(rgba.every((byte) => byte == 0), isTrue);
    });

    test('repaints when the colors, padding or background change', () {
      final base = painter(
        padding: 1,
        backgroundColor: const Color(0xFF000000),
      );
      expect(
        base.shouldRepaint(
          painter(padding: 2, backgroundColor: const Color(0xFF000000)),
        ),
        isTrue,
      );
      expect(
        base.shouldRepaint(
          painter(padding: 1, backgroundColor: const Color(0xFF111111)),
        ),
        isTrue,
      );
    });
  });

  test('QrPainter.withQr works with every kind of code', () {
    for (final level in QrErrorCorrectLevel.levels) {
      final qr = QrCode(3, level)..addData('hello');
      final painter = QrPainter.withQr(qr: qr);
      expect(painter.version, 3);
      expect(painter.errorCorrectionLevel, level);
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), const Size(100, 100));
      recorder.endRecording().dispose();
    }
  });
}
