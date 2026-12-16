/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

Future<ui.Image> _createSolidImage(int width, int height, Color color) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = color,
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}

Future<void> _pumpWithLogo(
  WidgetTester tester,
  Widget widget,
  String path,
) async {
  Future<void>? precacheFuture;
  await tester.pumpWidget(
    Builder(
      builder: (context) {
        precacheFuture = tester.runAsync(
          () => precacheImage(FileImage(File(path)), context),
        );
        return widget;
      },
    ),
  );
  await precacheFuture;
  await tester.pumpAndSettle();
}

void main() {
  group('Embedded logo clean cutout (#190, #232)', () {
    test('QrEmbeddedImageStyle equality includes safeArea fields', () {
      const base = QrEmbeddedImageStyle(
        size: Size.square(40),
        safeArea: true,
        safeAreaMultiplier: 1.1,
        safeAreaPadding: EdgeInsets.all(4),
      );
      const same = QrEmbeddedImageStyle(
        size: Size.square(40),
        safeArea: true,
        safeAreaMultiplier: 1.1,
        safeAreaPadding: EdgeInsets.all(4),
      );
      const diffSafeArea = QrEmbeddedImageStyle(
        size: Size.square(40),
        safeArea: false,
        safeAreaMultiplier: 1.1,
        safeAreaPadding: EdgeInsets.all(4),
      );
      const diffPadding = QrEmbeddedImageStyle(
        size: Size.square(40),
        safeArea: true,
        safeAreaMultiplier: 1.1,
        safeAreaPadding: EdgeInsets.all(8),
      );

      expect(base, equals(same));
      expect(base.hashCode, equals(same.hashCode));
      expect(base, isNot(equals(diffSafeArea)));
      expect(base, isNot(equals(diffPadding)));
    });

    testWidgets(
      'safeArea removes modules under logo and respects safeAreaPadding',
      (tester) async {
        late ui.Image transparentLogo;
        ByteData? withoutCutout;
        ByteData? withCutout;

        const canvasSize = 250.0;
        const logoSize = 40.0;
        const padding = 8.0;

        await tester.runAsync(() async {
          transparentLogo = await _createSolidImage(
            40,
            40,
            const Color(0x00000000),
          );

          final painterNoCutout = QrPainter(
            data: 'https://qrcraft.dev/cutout-verification-payload',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedImage: transparentLogo,
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(logoSize),
              safeArea: false,
            ),
          );

          final painterWithCutout = QrPainter(
            data: 'https://qrcraft.dev/cutout-verification-payload',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedImage: transparentLogo,
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(logoSize),
              safeArea: true,
              safeAreaPadding: EdgeInsets.all(padding),
            ),
          );

          final imgNoCutout = await painterNoCutout.toImage(canvasSize);
          withoutCutout =
              await imgNoCutout.toByteData(format: ui.ImageByteFormat.rawRgba);
          imgNoCutout.dispose();

          final imgWithCutout = await painterWithCutout.toImage(canvasSize);
          withCutout = await imgWithCutout.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          imgWithCutout.dispose();
          transparentLogo.dispose();
        });

        final bytesNoCutout = withoutCutout!.buffer.asUint8List();
        final bytesWithCutout = withCutout!.buffer.asUint8List();

        // Cutout region: centered [canvasSize/2 - (logoSize/2 + padding), ...]
        final start = ((canvasSize - logoSize) / 2 - padding).ceil();
        final end = ((canvasSize + logoSize) / 2 + padding).floor();
        const width = 250;

        var darkPixelsWithoutCutout = 0;
        var darkPixelsWithCutout = 0;
        for (var y = start; y < end; y++) {
          for (var x = start; x < end; x++) {
            final idx = (y * width + x) * 4;
            if (bytesNoCutout[idx + 3] > 0) {
              darkPixelsWithoutCutout++;
            }
            if (bytesWithCutout[idx + 3] > 0) {
              darkPixelsWithCutout++;
            }
          }
        }

        // Without cutout, modules are painted behind the logo.
        expect(darkPixelsWithoutCutout, greaterThan(0));
        // With cutout, ZERO dark pixels appear inside the padded safe area.
        expect(darkPixelsWithCutout, 0);

        // Finder patterns in top-left, top-right, bottom-left remain intact.
        int countDarkInBox(int x0, int y0, int boxSize) {
          var count = 0;
          for (var y = y0; y < y0 + boxSize; y++) {
            for (var x = x0; x < x0 + boxSize; x++) {
              final idx = (y * width + x) * 4;
              if (bytesWithCutout[idx + 3] > 0) {
                count++;
              }
            }
          }
          return count;
        }

        expect(countDarkInBox(10, 10, 30), greaterThan(100));
        expect(countDarkInBox(width - 40, 10, 30), greaterThan(100));
        expect(countDarkInBox(10, width - 40, 30), greaterThan(100));
      },
    );

    testWidgets(
      'renders golden for logo with clean safeArea cutout and padding',
      (tester) async {
        const logoPath = 'test/.images/logo_yakka.png';
        await _pumpWithLogo(
          tester,
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/logo-cutout-golden',
                  size: 240,
                  backgroundColor: const Color(0xFFFFFFFF),
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  embeddedImage: FileImage(File(logoPath)),
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size.square(44),
                    safeArea: true,
                    safeAreaPadding: EdgeInsets.all(6),
                  ),
                ),
              ),
            ),
          ),
          logoPath,
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/logo_cutout_padded_golden.png'),
        );
      },
    );
  });
}
