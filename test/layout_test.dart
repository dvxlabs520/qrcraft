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

import 'support/decode.dart';
import 'support/render.dart';

const _logo = Color(0xffff00ff);

/// Finds the box that holds the pixels for which [test] is true.
Rect _boxOf(
  Rendered r,
  bool Function(int red, int green, int blue, int a) test,
) {
  var left = r.width, top = r.height, right = -1, bottom = -1;
  for (var y = 0; y < r.height; y++) {
    for (var x = 0; x < r.width; x++) {
      final i = (y * r.width + x) * 4;
      if (test(r.rgba[i], r.rgba[i + 1], r.rgba[i + 2], r.rgba[i + 3])) {
        if (x < left) left = x;
        if (y < top) top = y;
        if (x > right) right = x;
        if (y > bottom) bottom = y;
      }
    }
  }
  return Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right + 1.0,
    bottom + 1.0,
  );
}

bool _isLogo(int r, int g, int b, int a) =>
    a > 200 && r > 240 && b > 240 && g < 20;

bool _isDark(int r, int g, int b, int a) =>
    a > 200 && r < 60 && g < 60 && b < 60;

void main() {
  group('a code in an area that is not square', () {
    Future<Rendered> render(
      WidgetTester tester,
      QrPainter painter, {
      EdgeInsetsGeometry padding = EdgeInsets.zero,
    }) async {
      late Rendered result;
      await tester.runAsync(() async {
        final image = await painter.toImage(
          200,
          padding: padding,
          backgroundColor: const Color(0xffffffff),
        );
        final rgba = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        result = Rendered(
          image.width,
          image.height,
          rgba.buffer.asUint8List(),
          Uint8List(0),
        );
        image.dispose();
      });
      return result;
    }

    QrPainter painter() => QrPainter(
      data: 'https://example.com/a-code-with-a-logo',
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      embeddedExclusionSize: const Size.square(40),
      embeddedImageStyle: const QrEmbeddedImageStyle(
        safeArea: true,
        safeAreaPadding: EdgeInsets.all(4),
        embeddedImageShape: EmbeddedImageShape.square,
        shapeColor: _logo,
      ),
    );

    testWidgets('the code, the logo and the clean area share one center', (
      tester,
    ) async {
      // The area is 160 x 200: the code is 160 x 160, centered.
      final r = await render(
        tester,
        painter(),
        padding: const EdgeInsets.only(left: 40),
      );
      final logo = _boxOf(r, _isLogo);
      expect(logo.size, const Size.square(40));
      expect(logo.center, const Offset(120, 100));

      final dark = _boxOf(r, _isDark);
      expect(dark.left, closeTo(40, 1));
      expect(dark.right, closeTo(200, 1));
      expect(dark.center.dy, closeTo(100, 1));

      // The clean area is 4 pixels wider than the logo on every side.
      final clean = Rect.fromCenter(
        center: logo.center,
        width: 48,
        height: 48,
      ).deflate(1);
      for (var y = clean.top.toInt(); y < clean.bottom; y++) {
        for (var x = clean.left.toInt(); x < clean.right; x++) {
          final i = (y * r.width + x) * 4;
          expect(
            _isDark(r.rgba[i], r.rgba[i + 1], r.rgba[i + 2], r.rgba[i + 3]),
            isFalse,
            reason: 'dark pixel in the clean area at $x,$y',
          );
        }
      }
    });

    testWidgets('a wide area is centered too', (
      tester,
    ) async {
      final wide = await render(
        tester,
        painter(),
        padding: const EdgeInsets.symmetric(vertical: 30),
      );
      final logo = _boxOf(wide, _isLogo);
      expect(logo.center, const Offset(100, 100));
      expect(_boxOf(wide, _isDark).center.dx, closeTo(100, 1));
    });

    testWidgets('the code can still be read', (tester) async {
      final r = await render(
        tester,
        painter(),
        padding: const EdgeInsets.only(left: 40),
      );
      expect(decodeQr(r), 'https://example.com/a-code-with-a-logo');
    });
  });
}
