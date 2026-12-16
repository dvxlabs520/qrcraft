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
  group('Separate eyeball color and style (PR #133, PR #188)', () {
    test('QrEyeballStyle and QrEyeStyle equality include eyeball fields', () {
      const a = QrEyeballStyle(
        shape: QrEyeShape.circle,
        color: Color(0xFFFF0000),
        borderRadius: 4,
      );
      const b = QrEyeballStyle(
        shape: QrEyeShape.circle,
        color: Color(0xFFFF0000),
        borderRadius: 4,
      );
      const c = QrEyeballStyle(
        shape: QrEyeShape.square,
        color: Color(0xFF00FF00),
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(
        const QrEyeStyle(eyeballStyle: a),
        isNot(equals(const QrEyeStyle(eyeballStyle: c))),
      );
    });

    testWidgets(
      'eyeballStyle.color paints inner dot independently from eye frame',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'eyeball separate color test',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        final painter = QrPainter.withQr(
          qr: qr,
          gapless: true,
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Color(0xFF0000FF),
            eyeballStyle: QrEyeballStyle(
              shape: QrEyeShape.circle,
              color: Color(0xFFFF0000),
            ),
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

        // Top-left eye outer frame pixel at module (0.5, 0.5) -> pure blue.
        final frameX = (0.5 * moduleSize).floor();
        final frameY = (0.5 * moduleSize).floor();
        final frameIdx = (frameY * size.toInt() + frameX) * 4;
        expect(bytes[frameIdx], 0x00);
        expect(bytes[frameIdx + 1], 0x00);
        expect(bytes[frameIdx + 2], 0xFF);
        expect(bytes[frameIdx + 3], 0xFF);

        // Top-left eyeball center at module (3.5, 3.5) -> pure red.
        final dotX = (3.5 * moduleSize).floor();
        final dotY = (3.5 * moduleSize).floor();
        final dotIdx = (dotY * size.toInt() + dotX) * 4;
        expect(bytes[dotIdx], 0xFF);
        expect(bytes[dotIdx + 1], 0x00);
        expect(bytes[dotIdx + 2], 0x00);
        expect(bytes[dotIdx + 3], 0xFF);
      },
    );

    testWidgets(
      'eyeballStyle.color overrides global gradient for inner dot only',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'eyeball color over gradient',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        final painter = QrPainter.withQr(
          qr: qr,
          gapless: true,
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFF00FF00), Color(0xFF0000FF)],
          ),
          eyeStyle: const QrEyeStyle(
            eyeballStyle: QrEyeballStyle(
              color: Color(0xFFFF0000),
            ),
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

        // Outer frame at (0.5, 0.5) gets green start of global gradient.
        final frameX = (0.5 * moduleSize).floor();
        final frameY = (0.5 * moduleSize).floor();
        final frameIdx = (frameY * size.toInt() + frameX) * 4;
        expect(bytes[frameIdx + 1], greaterThan(200));

        // Eyeball center at (3.5, 3.5) is solid red.
        final dotX = (3.5 * moduleSize).floor();
        final dotY = (3.5 * moduleSize).floor();
        final dotIdx = (dotY * size.toInt() + dotX) * 4;
        expect(bytes[dotIdx], 0xFF);
        expect(bytes[dotIdx + 1], 0x00);
        expect(bytes[dotIdx + 2], 0x00);
      },
    );

    testWidgets(
      'renders golden for mixed square frame and circular colored eyeball',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/eyeball-mixed-golden',
                  size: 220,
                  backgroundColor: const Color(0xFFFFFFFF),
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    borderRadius: 6,
                    color: Color(0xFF1A237E),
                    eyeballStyle: QrEyeballStyle(
                      shape: QrEyeShape.circle,
                      color: Color(0xFFE91E63),
                    ),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    color: Color(0xFF263238),
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile(
            './.golden/features/eyeball_mixed_shape_color_golden.png',
          ),
        );
      },
    );

    testWidgets(
      'renders golden for independent eyeball gradient with global gradient',
      (tester) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                child: QrImageView(
                  data: 'https://qrcraft.dev/eyeball-gradient-golden',
                  size: 220,
                  backgroundColor: const Color(0xFFFFFFFF),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFF0D47A1), Color(0xFF00ACC1)],
                  ),
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.circle,
                    eyeballStyle: QrEyeballStyle(
                      shape: QrEyeShape.square,
                      borderRadius: 4,
                      gradient: RadialGradient(
                        colors: <Color>[Color(0xFFFFD600), Color(0xFFFF6D00)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await expectLater(
          find.byType(QrImageView),
          matchesGoldenFile('./.golden/features/eyeball_gradient_golden.png'),
        );
      },
    );
  });
}
