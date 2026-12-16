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
  group('emptyColor support (#210)', () {
    test('shouldRepaint returns true when emptyColor changes', () {
      final qr = QrCode.fromData(
        data: 'empty color repaint',
        errorCorrectLevel: QrErrorCorrectLevel.L,
      );
      final p1 = QrPainter.withQr(
        qr: qr,
        emptyColor: const Color(0xFFFFFFFF),
      );
      final p2 = QrPainter.withQr(
        qr: qr,
        emptyColor: const Color(0xFFFFEB3B),
      );
      final p3 = QrPainter.withQr(
        qr: qr,
        emptyColor: const Color(0xFFFFFFFF),
      );

      expect(p1.shouldRepaint(p2), isTrue);
      expect(p1.shouldRepaint(p3), isFalse);
    });

    testWidgets(
      'default emptyColor leaves empty modules transparent',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'empty color default',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        final qrImage = QrImage(qr);
        final painter = QrPainter.withQr(
          qr: qr,
          gapless: true,
        );

        const size = 210.0;
        ByteData? rgba;
        await tester.runAsync(() async {
          final image = await painter.toImage(size);
          rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          image.dispose();
        });

        expect(rgba, isNotNull);
        final bytes = rgba!.buffer.asUint8List();
        final moduleSize = size / qr.moduleCount;

        // Find an empty non-finder module and verify it is transparent.
        var checkedEmpty = false;
        for (var y = 0; y < qr.moduleCount && !checkedEmpty; y++) {
          for (var x = 0; x < qr.moduleCount && !checkedEmpty; x++) {
            final isFinder = (y < 7 && x < 7) ||
                (y < 7 && x >= qr.moduleCount - 7) ||
                (y >= qr.moduleCount - 7 && x < 7);
            if (!isFinder && !qrImage.isDark(y, x)) {
              final px = ((x + 0.5) * moduleSize).floor();
              final py = ((y + 0.5) * moduleSize).floor();
              final offset = (py * size.toInt() + px) * 4;
              expect(bytes[offset + 3], 0);
              checkedEmpty = true;
            }
          }
        }
        expect(checkedEmpty, isTrue);
      },
    );

    testWidgets(
      'custom emptyColor paints empty modules and preserves dark modules',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'empty color custom',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        final qrImage = QrImage(qr);
        const emptyColor = Color(0xFFFFEE58); // R=255, G=238, B=88, A=255
        final painter = QrPainter.withQr(
          qr: qr,
          gapless: true,
          emptyColor: emptyColor,
        );

        const size = 210.0;
        ByteData? rgba;
        await tester.runAsync(() async {
          final image = await painter.toImage(size);
          rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          image.dispose();
        });

        final bytes = rgba!.buffer.asUint8List();
        final moduleSize = size / qr.moduleCount;

        var checkedEmpty = false;
        var checkedDark = false;
        for (var y = 0; y < qr.moduleCount; y++) {
          for (var x = 0; x < qr.moduleCount; x++) {
            final isFinder = (y < 7 && x < 7) ||
                (y < 7 && x >= qr.moduleCount - 7) ||
                (y >= qr.moduleCount - 7 && x < 7);
            if (isFinder) {
              continue;
            }
            final px = ((x + 0.5) * moduleSize).floor();
            final py = ((y + 0.5) * moduleSize).floor();
            final offset = (py * size.toInt() + px) * 4;
            if (!qrImage.isDark(y, x) && !checkedEmpty) {
              expect(bytes[offset], 0xFF);
              expect(bytes[offset + 1], 0xEE);
              expect(bytes[offset + 2], 0x58);
              expect(bytes[offset + 3], 0xFF);
              checkedEmpty = true;
            } else if (qrImage.isDark(y, x) && !checkedDark) {
              expect(bytes[offset], 0x00);
              expect(bytes[offset + 1], 0x00);
              expect(bytes[offset + 2], 0x00);
              expect(bytes[offset + 3], 0xFF);
              checkedDark = true;
            }
          }
        }
        expect(checkedEmpty, isTrue);
        expect(checkedDark, isTrue);
      },
    );

    testWidgets(
      'QrImageView renders golden with emptyColor distinct from background',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'emptyColor square golden',
                  size: 220,
                  backgroundColor: const Color(0xFFFFFFFF),
                  emptyColor: const Color(0xFFE3F2FD),
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF0D47A1),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF0D47A1),
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/empty_color_square_golden.png'),
        );
      },
    );

    testWidgets(
      'QrImageView renders golden with emptyColor and circle styles',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'emptyColor circle golden',
                  size: 220,
                  backgroundColor: const Color(0xFFFFFFFF),
                  emptyColor: const Color(0xFFFFF8E1),
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.circle,
                    color: Color(0xFFBF360C),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.circle,
                    color: Color(0xFFBF360C),
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/empty_color_circle_golden.png'),
        );
      },
    );
  });
}
