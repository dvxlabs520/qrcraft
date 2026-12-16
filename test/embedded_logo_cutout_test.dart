/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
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
          withoutCutout = await imgNoCutout.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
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
        const logoPath = 'test/.images/logo.png';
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

    testWidgets(
      'safeAreaPadding resolves EdgeInsetsDirectional for LTR and RTL',
      (tester) async {
        const canvasSize = 250.0;
        const logoSize = 40.0;
        const startExtra = 28.0;
        const style = QrEmbeddedImageStyle(
          size: Size.square(logoSize),
          safeArea: true,
          safeAreaPadding: EdgeInsetsDirectional.only(start: startExtra),
        );

        ByteData? ltrRgba;
        ByteData? rtlRgba;
        await tester.runAsync(() async {
          final logo = await _createSolidImage(40, 40, const Color(0x00000000));
          final painter = QrPainter(
            data: 'https://qrcraft.dev/rtl-safe-area-padding-test',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedImage: logo,
            embeddedImageStyle: style,
          );

          final ltrImg = await painter.toImage(
            canvasSize,
            textDirection: TextDirection.ltr,
          );
          ltrRgba = await ltrImg.toByteData(format: ui.ImageByteFormat.rawRgba);
          ltrImg.dispose();

          final rtlImg = await painter.toImage(
            canvasSize,
            textDirection: TextDirection.rtl,
          );
          rtlRgba = await rtlImg.toByteData(format: ui.ImageByteFormat.rawRgba);
          rtlImg.dispose();
          logo.dispose();
        });

        int countDark(Uint8List bytes, int x0, int x1, int y0, int y1) {
          var count = 0;
          for (var y = y0; y < y1; y++) {
            for (var x = x0; x < x1; x++) {
              final idx = (y * 250 + x) * 4;
              if (bytes[idx + 3] > 0) {
                count++;
              }
            }
          }
          return count;
        }

        final ltrBytes = ltrRgba!.buffer.asUint8List();
        final rtlBytes = rtlRgba!.buffer.asUint8List();
        // Logo is centered at [105, 145). Left extra band: [77, 105);
        // Right extra band: [145, 173).
        expect(countDark(ltrBytes, 79, 104, 106, 144), 0);
        expect(countDark(ltrBytes, 146, 171, 106, 144), greaterThan(0));
        expect(countDark(rtlBytes, 146, 171, 106, 144), 0);
        expect(countDark(rtlBytes, 79, 104, 106, 144), greaterThan(0));

        // Also verify QrImageView resolves EdgeInsetsDirectional from ambient
        // Directionality(textDirection: TextDirection.rtl) with an actual logo.
        const logoPath = 'test/.images/logo.png';
        final boundaryKey = GlobalKey();
        await _pumpWithLogo(
          tester,
          Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: QrImageView(
                  data: 'https://qrcraft.dev/rtl-safe-area-padding-test',
                  size: 250,
                  padding: EdgeInsets.zero,
                  backgroundColor: const Color(0xFFFFFFFF),
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  embeddedImage: FileImage(File(logoPath)),
                  embeddedImageStyle: style,
                ),
              ),
            ),
          ),
          logoPath,
        );

        ByteData? widgetRgba;
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          widgetRgba = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          image.dispose();
        });

        final widgetBytes = widgetRgba!.buffer.asUint8List();
        int countNonWhite(int x0, int x1, int y0, int y1) {
          var count = 0;
          for (var y = y0; y < y1; y++) {
            for (var x = x0; x < x1; x++) {
              final idx = (y * 250 + x) * 4;
              if (widgetBytes[idx] < 250 ||
                  widgetBytes[idx + 1] < 250 ||
                  widgetBytes[idx + 2] < 250) {
                count++;
              }
            }
          }
          return count;
        }

        // Under RTL, start=28 clears the right band [146, 171) while modules
        // remain painted on the left band [79, 104).
        expect(countNonWhite(146, 171, 106, 144), 0);
        expect(countNonWhite(79, 104, 106, 144), greaterThan(0));
      },
    );

    testWidgets(
      'QrImageView caches embeddedImage future across rebuilds and invalidates',
      (tester) async {
        late ui.Image imgA;
        late ui.Image imgB;
        await tester.runAsync(() async {
          imgA = await _createSolidImage(20, 20, const Color(0xFFFF0000));
          imgB = await _createSolidImage(20, 20, const Color(0xFF0000FF));
        });

        final providerA = _CountingImageProvider('a', imgA);
        final providerB = _CountingImageProvider('b', imgB);

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: QrImageView(
              data: 'first',
              size: 200,
              embeddedImage: providerA,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(providerA.resolveCount, 1);
        expect(find.byType(CustomPaint), findsOneWidget);

        // Rebuild with different data but the same embeddedImage provider:
        // must reuse the cached Future without re-resolving or flickering.
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: QrImageView(
              data: 'second',
              size: 200,
              embeddedImage: providerA,
            ),
          ),
        );
        expect(providerA.resolveCount, 1);
        expect(find.byType(CustomPaint), findsOneWidget);

        // Switch to a different embeddedImage provider: must invalidate cache.
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: QrImageView(
              data: 'second',
              size: 200,
              embeddedImage: providerB,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(providerB.resolveCount, 1);
        expect(find.byType(CustomPaint), findsOneWidget);

        // Unmount cleanly (verifies cloned image disposal on State.dispose).
        await tester.pumpWidget(const SizedBox.shrink());
        imgA.dispose();
        imgB.dispose();
      },
    );
  });
}

class _CountingImageProvider extends ImageProvider<_CountingImageProvider> {
  _CountingImageProvider(this.id, this.image);

  final String id;
  final ui.Image image;
  int resolveCount = 0;

  @override
  Future<_CountingImageProvider> obtainKey(ImageConfiguration configuration) {
    resolveCount++;
    return SynchronousFuture<_CountingImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _CountingImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      SynchronousFuture<ImageInfo>(ImageInfo(image: image.clone())),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _CountingImageProvider && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
