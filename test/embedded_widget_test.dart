/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

void main() {
  group('Embedded widget in QrImageView (#167)', () {
    test('throws assertion error if both embeddedImage and embeddedWidget set',
        () {
      expect(
        () => QrImageView(
          data: 'conflict',
          embeddedImage: MemoryImage(Uint8List(1)),
          embeddedWidget: const SizedBox.shrink(),
        ),
        throwsAssertionError,
      );
    });

    testWidgets('renders embeddedWidget centered in QrImageView', (
      tester,
    ) async {
      const badgeKey = Key('center-badge');
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: QrImageView(
              data: 'https://qrcraft.dev/embedded-widget',
              size: 240,
              backgroundColor: const Color(0xFFFFFFFF),
              errorCorrectionLevel: QrErrorCorrectLevel.H,
              embeddedWidget: Container(
                key: badgeKey,
                color: const Color(0xFF1E88E5),
              ),
              embeddedImageStyle: const QrEmbeddedImageStyle(
                size: Size.square(44),
                safeArea: true,
                safeAreaPadding: EdgeInsets.all(4),
              ),
            ),
          ),
        ),
      );

      final qrCenter = tester.getCenter(find.byType(QrImageView));
      final badgeCenter = tester.getCenter(find.byKey(badgeKey));
      expect(badgeCenter.dx, closeTo(qrCenter.dx, 0.5));
      expect(badgeCenter.dy, closeTo(qrCenter.dy, 0.5));
    });

    testWidgets(
      'clipShape circle wraps embeddedWidget with ClipOval',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'withQr embedded widget',
          errorCorrectLevel: QrErrorCorrectLevel.H,
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: QrImageView.withQr(
                qr: qr,
                size: 220,
                backgroundColor: const Color(0xFFFFFFFF),
                embeddedWidget: Container(color: const Color(0xFF43A047)),
                embeddedImageStyle: const QrEmbeddedImageStyle(
                  size: Size.square(40),
                  safeArea: true,
                  clipShape: EmbeddedImageShape.circle,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(ClipOval), findsOneWidget);
      },
    );

    testWidgets(
      'QrPainter.embeddedExclusionSize clears modules in safeArea cutout',
      (tester) async {
        const canvasSize = 240.0;
        const exclusionSize = 48.0;
        const padding = 6.0;
        ByteData? rgba;

        await tester.runAsync(() async {
          final painter = QrPainter(
            data: 'https://qrcraft.dev/exclusion-zone-test',
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            gapless: true,
            embeddedExclusionSize: const Size.square(exclusionSize),
            embeddedImageStyle: const QrEmbeddedImageStyle(
              safeArea: true,
              safeAreaPadding: EdgeInsets.all(padding),
            ),
          );
          final image = await painter.toImage(canvasSize);
          rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          image.dispose();
        });

        final bytes = rgba!.buffer.asUint8List();
        final start = ((canvasSize - exclusionSize) / 2 - padding).ceil();
        final end = ((canvasSize + exclusionSize) / 2 + padding).floor();
        const width = 240;

        var darkPixelsInCutout = 0;
        for (var y = start; y < end; y++) {
          for (var x = start; x < end; x++) {
            final idx = (y * width + x) * 4;
            if (bytes[idx + 3] > 0) {
              darkPixelsInCutout++;
            }
          }
        }
        expect(darkPixelsInCutout, 0);
      },
    );

    testWidgets(
      'renders golden for embedded widget with clean cutout',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/embedded-widget-golden',
                  size: 240,
                  backgroundColor: const Color(0xFFFFFFFF),
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  embeddedWidget: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF90CAF9),
                        width: 3,
                      ),
                    ),
                  ),
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size.square(44),
                    safeArea: true,
                    safeAreaPadding: EdgeInsets.all(6),
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/embedded_widget_cutout_golden.png'),
        );
      },
    );

    testWidgets(
      'renders golden for circular clipped embedded widget with cutout',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/embedded-widget-circle-golden',
                  size: 240,
                  backgroundColor: const Color(0xFFFFFFFF),
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  embeddedWidget: Container(
                    color: const Color(0xFFD81B60),
                    child: Center(
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFFFFF),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size.square(46),
                    safeArea: true,
                    safeAreaPadding: EdgeInsets.all(5),
                    clipShape: EmbeddedImageShape.circle,
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile(
            './.golden/features/embedded_widget_circle_clip_golden.png',
          ),
        );
      },
    );
  });
}
