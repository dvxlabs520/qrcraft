// Tests of the styling options working together with the public painters for
// eyes and data modules (QrEyePainter and QrDataModulePainter): gradients, the
// color of the eyeball, emptyColor, the clean area behind a logo and the
// export to an image. Every option has to work with the ready to use shapes
// and with a painter written by a user.

@Tags(['golden'])
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

import 'support/app.dart';
import 'support/decode.dart';
import 'support/render.dart';

const _data = 'Shapes, gradients and colors together';
const _size = 240.0;
const _red = Color(0xFFD32F2F);
const _blue = Color(0xFF1976D2);
const _pink = Color(0xFFE91E63);
const _yellow = Color(0xFFFFF59D);
const _navy = Color(0xFF0D2A4B);

final QrCode _qr = QrValidator.validate(data: _data).qrCode!;
final QrImage _image = QrImage(_qr);
final double _module = _size / _qr.moduleCount;

/// The color of the pixel at ([x], [y]), with the alpha.
Color _pixel(Rendered picture, double x, double y) {
  final i = (y.floor() * picture.width + x.floor()) * 4;
  return Color.fromARGB(
    picture.rgba[i + 3],
    picture.rgba[i],
    picture.rgba[i + 1],
    picture.rgba[i + 2],
  );
}

/// The color of the center of the module in [row] and [column].
Color _center(Rendered picture, int row, int column) =>
    _pixel(picture, (column + 0.5) * _module, (row + 0.5) * _module);

/// A data module that is a square a bit smaller than the module, painted with
/// whatever color or gradient the code asks for.
class _InsetModule extends QrDataModulePainter {
  const _InsetModule();

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    canvas.drawRect(
      module.bounds.deflate(module.bounds.width * 0.2),
      module.paint,
    );
  }
}

/// An eye that is a frame, a ring and a dot, all squares, painted with the
/// colors, gradients and `emptyColor` of the code.
class _PlainEye extends QrEyePainter {
  const _PlainEye();

  @override
  void paint(Canvas canvas, QrEyeGeometry eye) {
    final m = eye.moduleSize;
    canvas.drawDRRect(
      RRect.fromRectAndRadius(eye.bounds, Radius.zero),
      RRect.fromRectAndRadius(eye.bounds.deflate(m), Radius.zero),
      eye.framePaint,
    );
    canvas.drawDRRect(
      RRect.fromRectAndRadius(eye.bounds.deflate(m), Radius.zero),
      RRect.fromRectAndRadius(eye.bounds.deflate(2 * m), Radius.zero),
      eye.gapPaint,
    );
    canvas.drawRect(eye.dotBounds, eye.dotPaint);
  }
}

const _gradient = LinearGradient(colors: [_red, _blue]);

QrImageView _code({
  QrEyeStyle eyeStyle = const QrEyeStyle(),
  QrDataModuleStyle dataModuleStyle = const QrDataModuleStyle(),
  Color? emptyColor,
  Gradient? gradient,
  Color? backgroundColor,
  Widget? embeddedWidget,
  QrEmbeddedImageStyle embeddedImageStyle = const QrEmbeddedImageStyle(),
}) => QrImageView(
  data: _data,
  size: _size,
  padding: EdgeInsets.zero,
  backgroundColor: backgroundColor ?? const Color(0x00000000),
  emptyColor: emptyColor,
  gradient: gradient,
  eyeStyle: eyeStyle,
  dataModuleStyle: dataModuleStyle,
  embeddedWidget: embeddedWidget,
  embeddedImageStyle: embeddedImageStyle,
);

/// The first dark and the first light module, not in an eye, at the given
/// side of the code.
({int row, int column}) _find(
  bool dark, {
  required bool left,
  bool Function(int row, int column)? where,
}) {
  final count = _qr.moduleCount;
  bool inEye(int row, int column) =>
      (row < 8 && column < 8) ||
      (row < 8 && column >= count - 8) ||
      (row >= count - 8 && column < 8);
  final columns = [for (var c = 0; c < count; c++) c];
  for (final column in left ? columns : columns.reversed) {
    for (var row = 0; row < count; row++) {
      if (inEye(row, column)) continue;
      if (_image.isDark(row, column) != dark) continue;
      if (where != null && !where(row, column)) continue;
      return (row: row, column: column);
    }
  }
  throw StateError('No such module');
}

void main() {
  group('gradient', () {
    testWidgets('colors the modules of a custom painter', (tester) async {
      for (final painter in const <QrDataModulePainter>[
        QrDataModulePainter.circle(),
        QrDataModulePainter.rounded(borderRadius: 3),
        _InsetModule(),
      ]) {
        final picture = await renderWidget(
          tester,
          _code(
            gradient: _gradient,
            dataModuleStyle: QrDataModuleStyle(painter: painter),
          ),
        );
        final left = _find(true, left: true);
        final right = _find(true, left: false);
        final onLeft = _center(picture, left.row, left.column);
        final onRight = _center(picture, right.row, right.column);
        expect(onLeft.r, greaterThan(onLeft.b), reason: '$painter, left');
        expect(onRight.b, greaterThan(onRight.r), reason: '$painter, right');
      }
    });

    testWidgets('colors the eyes of a custom painter', (tester) async {
      for (final painter in const <QrEyePainter>[
        QrEyePainter.square(borderRadius: 8),
        QrEyePainter.circle(),
        _PlainEye(),
      ]) {
        final picture = await renderWidget(
          tester,
          _code(
            eyeStyle: QrEyeStyle(gradient: _gradient, painter: painter),
          ),
        );
        // The same point of the frame in the left and in the right eye. Each
        // eye has the whole gradient, from red to blue.
        final y = 3.5 * _module;
        final topLeft = _pixel(picture, 0.5 * _module, y);
        final topRight = _pixel(picture, _size - 0.5 * _module, y);
        expect(topLeft.r, greaterThan(topLeft.b), reason: '$painter');
        expect(topRight.b, greaterThan(topRight.r), reason: '$painter');
      }
    });

    testWidgets('the gradient of the whole code reaches the eyes', (
      tester,
    ) async {
      final picture = await renderWidget(
        tester,
        _code(
          gradient: _gradient,
          eyeStyle: const QrEyeStyle(painter: QrEyePainter.circle()),
        ),
      );
      // One gradient over the whole code: the left eye is red and the right
      // one is blue.
      final y = 3.5 * _module;
      final left = _pixel(picture, 3.5 * _module, 0.5 * _module);
      final right = _pixel(picture, _size - 3.5 * _module, 0.5 * _module);
      expect(left.r, greaterThan(left.b));
      expect(right.b, greaterThan(right.r));
      expect(y, isPositive);
    });
  });

  group('eyeball', () {
    testWidgets('has its own color with every eye painter', (tester) async {
      for (final painter in const <QrEyePainter>[
        QrEyePainter.square(borderRadius: 8),
        QrEyePainter.circle(),
        _PlainEye(),
      ]) {
        final picture = await renderWidget(
          tester,
          _code(
            eyeStyle: QrEyeStyle(
              color: _navy,
              painter: painter,
              eyeballStyle: const QrEyeballStyle(color: _pink),
            ),
          ),
        );
        expect(
          _pixel(picture, 3.5 * _module, 3.5 * _module),
          _pink,
          reason: '$painter, dot',
        );
        expect(
          _pixel(picture, 0.5 * _module, 3.5 * _module),
          _navy,
          reason: '$painter, frame',
        );
      }
    });

    testWidgets('has its own gradient', (tester) async {
      final picture = await renderWidget(
        tester,
        _code(
          eyeStyle: const QrEyeStyle(
            color: _navy,
            painter: QrEyePainter.circle(),
            eyeballStyle: QrEyeballStyle(gradient: _gradient),
          ),
        ),
      );
      final dot = _pixel(picture, 2.7 * _module, 3.5 * _module);
      final other = _pixel(picture, 4.3 * _module, 3.5 * _module);
      expect(dot.r, greaterThan(dot.b));
      expect(other.b, greaterThan(other.r));
      expect(_pixel(picture, 0.5 * _module, 3.5 * _module), _navy);
    });

    testWidgets('follows the shape and radius it asks for', (tester) async {
      // A circle eye with a square eyeball, and a square eye with a round one.
      final circleWithSquareDot = await renderWidget(
        tester,
        _code(
          eyeStyle: const QrEyeStyle(
            painter: QrEyePainter.circle(),
            eyeballStyle: QrEyeballStyle(shape: QrEyeShape.square),
          ),
        ),
      );
      final squareWithRoundDot = await renderWidget(
        tester,
        _code(
          eyeStyle: const QrEyeStyle(
            painter: QrEyePainter.square(),
            eyeballStyle: QrEyeballStyle(shape: QrEyeShape.circle),
          ),
        ),
      );
      // The corner of the eyeball is dark when it is square, and light when
      // it is round.
      final corner = 2.3 * _module;
      expect(_pixel(circleWithSquareDot, corner, corner).a, 1.0);
      expect(_pixel(squareWithRoundDot, corner, corner).a, 0);
    });
  });

  group('emptyColor', () {
    testWidgets('paints the light modules with the shape of the painter', (
      tester,
    ) async {
      for (final painter in const <QrDataModulePainter>[
        QrDataModulePainter.circle(),
        QrDataModulePainter.rounded(borderRadius: 3),
        _InsetModule(),
      ]) {
        final picture = await renderWidget(
          tester,
          _code(
            emptyColor: _yellow,
            dataModuleStyle: QrDataModuleStyle(painter: painter),
          ),
        );
        final light = _find(false, left: true);
        final dark = _find(true, left: true);
        expect(
          _center(picture, light.row, light.column),
          _yellow,
          reason: '$painter, light',
        );
        expect(
          _center(picture, dark.row, dark.column),
          const Color(0xFF000000),
          reason: '$painter, dark',
        );
      }
    });

    testWidgets('does not paint light modules when it is transparent', (
      tester,
    ) async {
      final picture = await renderWidget(
        tester,
        _code(
          dataModuleStyle: const QrDataModuleStyle(
            painter: QrDataModulePainter.circle(),
          ),
        ),
      );
      final light = _find(false, left: true);
      expect(_center(picture, light.row, light.column).a, 0);
    });

    testWidgets('fills the ring of every eye painter', (tester) async {
      for (final painter in const <QrEyePainter>[
        QrEyePainter.square(),
        QrEyePainter.square(borderRadius: 8),
        QrEyePainter.circle(),
        _PlainEye(),
      ]) {
        final picture = await renderWidget(
          tester,
          _code(
            emptyColor: _yellow,
            eyeStyle: QrEyeStyle(painter: painter),
          ),
        );
        // The middle of the ring, on the left of the dot, is inside the ring
        // of every shape. The frame next to it keeps its own color.
        expect(
          _pixel(picture, 1.5 * _module, 3.5 * _module),
          _yellow,
          reason: '$painter, ring',
        );
        expect(
          _pixel(picture, 0.5 * _module, 3.5 * _module),
          const Color(0xFF000000),
          reason: '$painter, frame',
        );
        expect(
          _pixel(picture, 3.5 * _module, 3.5 * _module),
          const Color(0xFF000000),
          reason: '$painter, dot',
        );
      }
    });

    testWidgets('fills the ring of the eye shapes too', (tester) async {
      for (final shape in QrEyeShape.values) {
        final picture = await renderWidget(
          tester,
          _code(
            emptyColor: _yellow,
            eyeStyle: QrEyeStyle(eyeShape: shape),
          ),
        );
        expect(
          _pixel(picture, 1.5 * _module, 3.5 * _module),
          _yellow,
          reason: '$shape, ring',
        );
        // The frame is not painted over by the ring.
        expect(
          _pixel(picture, 0.5 * _module, 3.5 * _module),
          const Color(0xFF000000),
          reason: '$shape, frame',
        );
      }
    });
  });

  group('logo area', () {
    testWidgets('is left clean by every data module painter', (tester) async {
      for (final painter in const <QrDataModulePainter>[
        QrDataModulePainter.circle(),
        QrDataModulePainter.rounded(borderRadius: 3),
        _InsetModule(),
      ]) {
        final picture = await renderWidget(
          tester,
          _code(
            emptyColor: _yellow,
            dataModuleStyle: QrDataModuleStyle(painter: painter),
            embeddedWidget: const SizedBox(),
            embeddedImageStyle: const QrEmbeddedImageStyle(
              size: Size.square(80),
              safeArea: true,
            ),
          ),
        );
        // Nothing, not even the emptyColor, is painted in the 80 x 80 area.
        for (var y = 80.0; y < 160; y += 4) {
          for (var x = 80.0; x < 160; x += 4) {
            expect(_pixel(picture, x, y).a, 0, reason: '$painter at $x, $y');
          }
        }
        // But it is painted around it.
        expect(
          _pixel(picture, 60, 60).a + _pixel(picture, 180, 180).a,
          greaterThan(0),
          reason: '$painter',
        );
      }
    });
  });

  group('everything together', () {
    final style = QrDataModuleStyle(
      painter: const QrDataModulePainter.rounded(borderRadius: 3),
      gradient: const LinearGradient(colors: [_navy, Color(0xFF004D40)]),
    );
    final eyes = const QrEyeStyle(
      painter: QrEyePainter.square(borderRadius: 10),
      color: _navy,
      eyeballStyle: QrEyeballStyle(color: Color(0xFF8E0000)),
    );

    testWidgets('looks the same, as a golden', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Center(
            child: RepaintBoundary(
              child: QrImageView(
                data: _data,
                size: _size,
                padding: const EdgeInsetsDirectional.only(start: 8, end: 20),
                backgroundColor: const Color(0xFFFFFFFF),
                emptyColor: const Color(0xFFE8F5E9),
                dataModuleStyle: style,
                eyeStyle: eyes,
                embeddedWidget: const SizedBox.square(
                  dimension: 64,
                  child: ColoredBox(color: _pink),
                ),
                embeddedImageStyle: const QrEmbeddedImageStyle(
                  size: Size.square(64),
                  safeArea: true,
                  safeAreaPadding: EdgeInsets.all(4),
                  clipShape: EmbeddedImageShape.circle,
                ),
              ),
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('./.golden/combined_everything.png'),
      );
    });

    testWidgets('is read by a decoder, on screen and as a PNG', (tester) async {
      final view = _code(
        backgroundColor: const Color(0xFFFFFFFF),
        emptyColor: const Color(0xFFE8F5E9),
        dataModuleStyle: style,
        eyeStyle: eyes,
      );
      expect(decodeQr(await renderWidget(tester, view)), _data);

      late final Uint8List? png;
      await tester.runAsync(() async => png = await view.toPngBytes());
      expect(png, isNotNull);
      expect(decodeQr(await decodePng(tester, png!)), _data);
    });

    testWidgets('the exporter paints the same as the widget', (tester) async {
      final view = _code(
        backgroundColor: const Color(0xFFFFFFFF),
        emptyColor: const Color(0xFFE8F5E9),
        dataModuleStyle: style,
        eyeStyle: eyes,
      );
      final onScreen = await renderWidget(tester, view);
      late final Uint8List? png;
      await tester.runAsync(() async => png = await view.toPngBytes());
      final exported = await decodePng(tester, png!);
      expect(exported.width, onScreen.width);
      var different = 0;
      for (var i = 0; i < exported.rgba.length; i++) {
        if ((exported.rgba[i] - onScreen.rgba[i]).abs() > 1) {
          different++;
        }
      }
      expect(different, 0);
    });

    testWidgets('a code made of bytes can be exported too', (tester) async {
      final view = QrImageView.fromBytes(
        data: Uint8List.fromList(_data.codeUnits),
        size: _size,
        padding: EdgeInsets.zero,
        backgroundColor: const Color(0xFFFFFFFF),
        dataModuleStyle: style,
        eyeStyle: eyes,
      );
      late final Uint8List? png;
      await tester.runAsync(() async => png = await view.toPngBytes());
      expect(decodeQr(await decodePng(tester, png!)), _data);
    });
  });
}
