/*
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:example/samples.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxing2/qrcode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final sample in [Sample.gradient, Sample.dots, Sample.logo]) {
    test('render and read ${sample.name}', () async {
      final view = sample.view(destination, 287);
      final png = (await view.toPngBytes(pixelRatio: 2))!;
      // Read the actual PNG and a thumbnail the size of the README preview.
      for (final width in [574, 164]) {
        final codec = await ui.instantiateImageCodec(png, targetWidth: width);
        addTearDown(codec.dispose);
        final image = (await codec.getNextFrame()).image;
        addTearDown(image.dispose);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final pixels = Int32List(width * width);
        // Version 3 has 29 modules, plus six white modules on each side.
        final margin = width * 4 ~/ 41;
        for (var i = 0; i < pixels.length; i++) {
          final rgba = data!.getUint32(i * 4);
          pixels[i] = (rgba >>> 8) | (rgba << 24);
          final x = i % width;
          final y = i ~/ width;
          if (x < margin ||
              x >= width - margin ||
              y < margin ||
              y >= width - margin) {
            if (rgba != 0xffffffff) {
              fail('The white margin is interrupted at ($x, $y).');
            }
          }
        }
        final source = RGBLuminanceSource(width, width, pixels);
        final bitmap = BinaryBitmap(HybridBinarizer(source));
        expect(QRCodeReader().decode(bitmap).text, destination);
      }
      final file = File('../doc/gallery/${sample.name}.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(png);
    });
  }
}
