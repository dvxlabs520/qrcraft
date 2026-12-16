/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

@Tags(['golden'])
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

const List<int> _pngMagicHeader = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
];

void main() {
  group('Export to ui.Image and PNG bytes (#225, #189, #170)', () {
    test('QrImageView.toImage throws ArgumentError when size is omitted', () {
      final view = QrImageView(data: 'no size');
      expect(view.toImage(), throwsArgumentError);
    });

    group('error contract (QA-8)', () {
      test('QrExporter throws ArgumentError on invalid arguments', () async {
        await expectLater(
          QrExporter.toPngBytes(size: 200),
          throwsArgumentError,
        );
        final qr = QrCode.fromData(
          data: 'ok',
          errorCorrectLevel: QrErrorCorrectLevel.L,
        );
        await expectLater(
          QrExporter.toPngBytes(data: 'ok', qr: qr, size: 200),
          throwsArgumentError,
        );
        await expectLater(
          QrExporter.toPngBytes(data: 'ok', size: 0),
          throwsArgumentError,
        );
        await expectLater(
          QrExporter.toImageData(data: 'ok', size: -10),
          throwsArgumentError,
        );
        await expectLater(
          QrExporter.toImage(data: 'ok', size: 200, pixelRatio: 0),
          throwsArgumentError,
        );
        await expectLater(
          QrExporter.toPngBytes(
            data: 'ok',
            size: 100,
            padding: const EdgeInsets.all(60),
          ),
          throwsArgumentError,
        );
      });

      test(
        'QrExporter throws QrUnsupportedVersionException on invalid version',
        () async {
          await expectLater(
            QrExporter.toPngBytes(data: 'ok', version: 41, size: 200),
            throwsA(isA<QrUnsupportedVersionException>()),
          );
          await expectLater(
            QrExporter.toImageData(data: 'ok', version: 0, size: 200),
            throwsA(isA<QrUnsupportedVersionException>()),
          );
        },
      );

      test(
        'QrExporter throws InputTooLongException when payload exceeds capacity',
        () async {
          await expectLater(
            QrExporter.toPngBytes(data: 'a' * 5000, size: 200),
            throwsA(isA<InputTooLongException>()),
          );
          await expectLater(
            QrExporter.toImageData(data: 'a' * 200, version: 1, size: 200),
            throwsA(isA<InputTooLongException>()),
          );
          await expectLater(
            QrExporter.toImage(data: 'a' * 200, version: 1, size: 200),
            throwsA(isA<InputTooLongException>()),
          );
        },
      );

      test(
        'QrPainter export methods throw ArgumentError on invalid params',
        () async {
          final painter = QrPainter(data: 'ok', version: QrVersions.auto);
          expect(() => painter.toPicture(0), throwsArgumentError);
          expect(() => painter.toPicture(-5), throwsArgumentError);
          expect(
            () => painter.toPicture(200, pixelRatio: 0),
            throwsArgumentError,
          );
          expect(
            () => painter.toPicture(100, padding: const EdgeInsets.all(50)),
            throwsArgumentError,
          );
          await expectLater(painter.toImage(0), throwsArgumentError);
          await expectLater(painter.toImageData(0), throwsArgumentError);
          await expectLater(painter.toPngBytes(0), throwsArgumentError);
        },
      );

      test(
        'QrImageView export methods propagate validation and arg errors',
        () async {
          final tooLong = QrImageView(data: 'a' * 5000, size: 200);
          await expectLater(
            tooLong.toPngBytes(),
            throwsA(isA<InputTooLongException>()),
          );
          final invalidSize = QrImageView(data: 'ok', size: 200);
          await expectLater(
            invalidSize.toPngBytes(size: -1),
            throwsArgumentError,
          );
          await expectLater(
            invalidSize.toPngBytes(pixelRatio: 0),
            throwsArgumentError,
          );
        },
      );
    });

    testWidgets(
      'QrPainter.toImage respects backgroundColor, padding, and pixelRatio',
      (tester) async {
        final painter = QrPainter(
          data: 'https://qrcraft.dev/export-painter',
          version: QrVersions.auto,
          gapless: true,
          emptyColor: const Color(0xFFE3F2FD),
        );

        late int width;
        late int height;
        ByteData? rgba;
        Uint8List? pngBytes;

        await tester.runAsync(() async {
          final image = await painter.toImage(
            200,
            backgroundColor: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.all(16),
            pixelRatio: 2.0,
          );
          width = image.width;
          height = image.height;
          rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          image.dispose();

          pngBytes = await painter.toPngBytes(
            200,
            backgroundColor: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.all(16),
            pixelRatio: 2.0,
          );
        });

        expect(width, 400);
        expect(height, 400);

        // Corner pixel inside quiet-zone padding must be solid white.
        final pixels = rgba!.buffer.asUint8List();
        const cornerIdx = (4 * 400 + 4) * 4;
        expect(pixels[cornerIdx], 0xFF);
        expect(pixels[cornerIdx + 1], 0xFF);
        expect(pixels[cornerIdx + 2], 0xFF);
        expect(pixels[cornerIdx + 3], 0xFF);

        // Valid PNG signature.
        expect(pngBytes, isNotNull);
        expect(pngBytes!.sublist(0, 8), _pngMagicHeader);
      },
    );

    testWidgets(
      'QrExporter.toPngBytes supports pre-built QrCode and ImageProvider logo',
      (tester) async {
        final qr = QrCode.fromData(
          data: 'https://qrcraft.dev/exporter-with-logo',
          errorCorrectLevel: QrErrorCorrectLevel.H,
        );

        Uint8List? pngBytes;
        await tester.runAsync(() async {
          pngBytes = await QrExporter.toPngBytes(
            qr: qr,
            size: 300,
            backgroundColor: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.all(12),
            emptyColor: const Color(0xFFF5F5F5),
            embeddedImageProvider: FileImage(File('test/.images/logo.png')),
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(56),
              safeArea: true,
              safeAreaPadding: EdgeInsets.all(6),
              clipShape: EmbeddedImageShape.circle,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF1A237E), Color(0xFF00897B)],
            ),
          );
        });

        expect(pngBytes, isNotNull);
        expect(pngBytes!.length, greaterThan(1000));
        expect(pngBytes!.sublist(0, 8), _pngMagicHeader);
      },
    );

    testWidgets(
      'QrImageView.toPngBytes exports full styled QR matching golden',
      (tester) async {
        final view = QrImageView(
          data: 'https://qrcraft.dev/full-styled-export-golden',
          size: 300,
          padding: const EdgeInsets.all(16),
          backgroundColor: const Color(0xFFFFFFFF),
          emptyColor: const Color(0xFFF3E5F5),
          errorCorrectionLevel: QrErrorCorrectLevel.H,
          embeddedImage: FileImage(File('test/.images/logo.png')),
          embeddedImageStyle: const QrEmbeddedImageStyle(
            size: Size.square(54),
            safeArea: true,
            safeAreaPadding: EdgeInsets.all(6),
            clipShape: EmbeddedImageShape.circle,
          ),
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            borderRadius: 8,
            color: Color(0xFF4A148C),
            eyeballStyle: QrEyeballStyle(
              shape: QrEyeShape.circle,
              color: Color(0xFFE91E63),
            ),
          ),
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF4A148C), Color(0xFF00ACC1)],
            ),
          ),
        );

        Uint8List? pngBytes;
        await tester.runAsync(() async {
          pngBytes = await view.toPngBytes();
        });

        expect(pngBytes, isNotNull);
        expect(pngBytes!.sublist(0, 8), _pngMagicHeader);

        final provider = MemoryImage(pngBytes!);
        Future<void>? precacheFuture;
        await tester.pumpWidget(
          Builder(
            builder: (context) {
              precacheFuture = tester.runAsync(
                () => precacheImage(provider, context),
              );
              return Center(
                child: RepaintBoundary(
                  child: SizedBox(
                    width: 300,
                    height: 300,
                    child: Image(image: provider),
                  ),
                ),
              );
            },
          ),
        );
        await precacheFuture;
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(RepaintBoundary),
          matchesGoldenFile(
            './.golden/features/exporter_styled_png_golden.png',
          ),
        );
      },
    );
  });
}
