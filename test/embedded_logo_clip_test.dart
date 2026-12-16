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
  group('Embedded logo clipping (#216)', () {
    test('QrEmbeddedImageStyle equality includes clipShape', () {
      const a = QrEmbeddedImageStyle(clipShape: EmbeddedImageShape.circle);
      const b = QrEmbeddedImageStyle(clipShape: EmbeddedImageShape.circle);
      const c = QrEmbeddedImageStyle(clipShape: EmbeddedImageShape.none);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });

    testWidgets(
      'clipShape circle clips square logo corners while preserving center',
      (tester) async {
        const canvasSize = 240.0;
        const logoSize = 60.0;
        ByteData? rgba;

        await tester.runAsync(() async {
          final redSquare = await _createSolidImage(
            60,
            60,
            const Color(0xFFFF0000),
          );
          final painter = QrPainter(
            data: 'https://qrcraft.dev/clip-circle-test',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedImage: redSquare,
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(logoSize),
              safeArea: true,
              safeAreaPadding: EdgeInsets.all(6),
              clipShape: EmbeddedImageShape.circle,
            ),
          );

          final image = await painter.toImage(canvasSize);
          rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          image.dispose();
          redSquare.dispose();
        });

        final bytes = rgba!.buffer.asUint8List();
        const width = 240;

        // Center pixel (120, 120) must be opaque red.
        const centerIdx = (120 * width + 120) * 4;
        expect(bytes[centerIdx], 0xFF);
        expect(bytes[centerIdx + 1], 0x00);
        expect(bytes[centerIdx + 2], 0x00);
        expect(bytes[centerIdx + 3], 0xFF);

        // Top-left corner of the 60x60 logo box is (90, 90); pixel (91, 91) is
        // outside the inscribed circle and inside the safeArea, so it must be
        // transparent (clipped away).
        const cornerIdx = (91 * width + 91) * 4;
        expect(bytes[cornerIdx + 3], 0);
      },
    );

    testWidgets(
      'embeddedImageShape circle without clipShape keeps rectangular cutout',
      (tester) async {
        const canvasSize = 240.0;
        const logoSize = 60.0;
        ByteData? rectCutoutRgba;
        ByteData? circleCutoutRgba;

        await tester.runAsync(() async {
          final logo = await _createSolidImage(
            60,
            60,
            const Color(0x00000000),
          );
          final rectPainter = QrPainter(
            data: 'https://qrcraft.dev/safe-area-shape-compat-test',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedImage: logo,
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(logoSize),
              safeArea: true,
              embeddedImageShape: EmbeddedImageShape.circle,
              shapeColor: Color(0x00000000),
            ),
          );
          final circlePainter = QrPainter(
            data: 'https://qrcraft.dev/safe-area-shape-compat-test',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedImage: logo,
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(logoSize),
              safeArea: true,
              clipShape: EmbeddedImageShape.circle,
            ),
          );

          final rectImg = await rectPainter.toImage(canvasSize);
          rectCutoutRgba =
              await rectImg.toByteData(format: ui.ImageByteFormat.rawRgba);
          rectImg.dispose();

          final circleImg = await circlePainter.toImage(canvasSize);
          circleCutoutRgba =
              await circleImg.toByteData(format: ui.ImageByteFormat.rawRgba);
          circleImg.dispose();
          logo.dispose();
        });

        final rectBytes = rectCutoutRgba!.buffer.asUint8List();
        final circleBytes = circleCutoutRgba!.buffer.asUint8List();
        const width = 240;

        // Inside the 60x60 bounding box [90, 150), the rectangular cutout
        // removes all dark pixels (including corners outside the circle),
        // while the circular cutout leaves dark modules in the corners.
        var darkInRectBox = 0;
        var darkInCircleBox = 0;
        for (var y = 90; y < 150; y++) {
          for (var x = 90; x < 150; x++) {
            final idx = (y * width + x) * 4;
            if (rectBytes[idx + 3] > 0) {
              darkInRectBox++;
            }
            if (circleBytes[idx + 3] > 0) {
              darkInCircleBox++;
            }
          }
        }
        expect(darkInRectBox, 0);
        expect(darkInCircleBox, greaterThan(0));
      },
    );

    testWidgets(
      'renders golden for circular clipped logo with clean cutout',
      (tester) async {
        const logoPath = 'test/.images/logo_yakka.png';
        await _pumpWithLogo(
          tester,
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/logo-clip-circle-golden',
                  size: 240,
                  backgroundColor: const Color(0xFFFFFFFF),
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  embeddedImage: FileImage(File(logoPath)),
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size.square(48),
                    safeArea: true,
                    safeAreaPadding: EdgeInsets.all(5),
                    clipShape: EmbeddedImageShape.circle,
                  ),
                ),
              ),
            ),
          ),
          logoPath,
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/logo_clip_circle_golden.png'),
        );
      },
    );

    testWidgets(
      'renders golden for rounded-square clipped logo with cutout',
      (tester) async {
        const logoPath = 'test/.images/logo_yakka.png';
        await _pumpWithLogo(
          tester,
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/logo-clip-rounded-golden',
                  size: 240,
                  backgroundColor: const Color(0xFFFFFFFF),
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  embeddedImage: FileImage(File(logoPath)),
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size.square(48),
                    safeArea: true,
                    safeAreaPadding: EdgeInsets.all(5),
                    clipShape: EmbeddedImageShape.square,
                    borderRadius: 12,
                  ),
                ),
              ),
            ),
          ),
          logoPath,
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/logo_clip_rounded_golden.png'),
        );
      },
    );
  });
}
