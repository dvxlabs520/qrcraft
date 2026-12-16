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
  group('Gradient support for data modules and eyes (#143)', () {
    test('QrEyeStyle and QrDataModuleStyle equality include gradient', () {
      const gradA = LinearGradient(
        colors: <Color>[Color(0xFFFF0000), Color(0xFF0000FF)],
      );
      const gradB = LinearGradient(
        colors: <Color>[Color(0xFF00FF00), Color(0xFF0000FF)],
      );

      expect(
        const QrEyeStyle(gradient: gradA),
        equals(const QrEyeStyle(gradient: gradA)),
      );
      expect(
        const QrEyeStyle(gradient: gradA).hashCode,
        equals(const QrEyeStyle(gradient: gradA).hashCode),
      );
      expect(
        const QrEyeStyle(gradient: gradA),
        isNot(equals(const QrEyeStyle(gradient: gradB))),
      );

      expect(
        const QrDataModuleStyle(gradient: gradA),
        equals(const QrDataModuleStyle(gradient: gradA)),
      );
      expect(
        const QrDataModuleStyle(gradient: gradA).hashCode,
        equals(const QrDataModuleStyle(gradient: gradA).hashCode),
      );
      expect(
        const QrDataModuleStyle(gradient: gradA),
        isNot(equals(const QrDataModuleStyle(gradient: gradB))),
      );
    });

    testWidgets(
      'global gradient preserves opaque emptyColor without bleeding over it',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'gradient + emptyColor test',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        final qrImage = QrImage(qr);
        const emptyColor = Color(0xFFFFFFFF);
        final painter = QrPainter.withQr(
          qr: qr,
          gapless: true,
          emptyColor: emptyColor,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFFF0000), Color(0xFF0000FF)],
          ),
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

        // Verify empty modules stay pure white (not overwritten by gradient).
        var checkedEmpty = false;
        for (var y = 0; y < qr.moduleCount && !checkedEmpty; y++) {
          for (var x = 0; x < qr.moduleCount && !checkedEmpty; x++) {
            final isFinder = (y < 7 && x < 7) ||
                (y < 7 && x >= qr.moduleCount - 7) ||
                (y >= qr.moduleCount - 7 && x < 7);
            if (!isFinder && !qrImage.isDark(y, x)) {
              final px = ((x + 0.5) * moduleSize).floor();
              final py = ((y + 0.5) * moduleSize).floor();
              final idx = (py * size.toInt() + px) * 4;
              expect(bytes[idx], 0xFF);
              expect(bytes[idx + 1], 0xFF);
              expect(bytes[idx + 2], 0xFF);
              expect(bytes[idx + 3], 0xFF);
              checkedEmpty = true;
            }
          }
        }
        expect(checkedEmpty, isTrue);

        // Verify top-left finder eye dot is reddish (start of gradient).
        final topLeftDotX = (3.5 * moduleSize).floor();
        final topLeftDotY = (3.5 * moduleSize).floor();
        final tlIdx = (topLeftDotY * size.toInt() + topLeftDotX) * 4;
        expect(bytes[tlIdx], greaterThan(bytes[tlIdx + 2]));
      },
    );

    testWidgets(
      'separate eyeStyle.gradient and dataModuleStyle.gradient apply cleanly',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'separate gradients test',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        final painter = QrPainter.withQr(
          qr: qr,
          gapless: true,
          eyeStyle: const QrEyeStyle(
            gradient: LinearGradient(
              colors: <Color>[Color(0xFF00FF00), Color(0xFF00CC00)],
            ),
          ),
          dataModuleStyle: const QrDataModuleStyle(
            color: Color(0xFF0000FF),
          ),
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

        // Top-left finder dot should be green (from eyeStyle.gradient).
        final dotX = (3.5 * moduleSize).floor();
        final dotY = (3.5 * moduleSize).floor();
        final dotIdx = (dotY * size.toInt() + dotX) * 4;
        expect(bytes[dotIdx + 1], greaterThan(200));
        expect(bytes[dotIdx + 2], lessThan(20));
      },
    );

    testWidgets(
      'renders golden for global gradient on opaque white background',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/gradient-global-golden',
                  size: 220,
                  backgroundColor: const Color(0xFFFFFFFF),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color(0xFFFBAB66),
                      Color(0xFFF7418C),
                      Color(0xFF5C27FE),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/gradient_global_golden.png'),
        );
      },
    );

    testWidgets(
      'renders golden for separate eye and data module gradients',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/gradient-separate-golden',
                  size: 220,
                  backgroundColor: const Color(0xFFFFFFFF),
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[Color(0xFFFF6F00), Color(0xFFD50000)],
                    ),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[Color(0xFF1565C0), Color(0xFF00897B)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile(
            './.golden/features/gradient_separate_eyes_modules_golden.png',
          ),
        );
      },
    );
  });
}
