// Tests of the public painters for eyes and data modules (QrEyePainter and
// QrDataModulePainter): the ready to use shapes, a painter written by a user,
// and that every picture can still be read by a QR decoder.

@Tags(['golden'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

import 'support/app.dart';
import 'support/decode.dart';
import 'support/render.dart';

const _data = 'Shapes for the eyes and the modules';
const _blue = Color(0xFF2196F3);

/// A user made data module: a square that is a bit smaller than the module.
class _InsetModule extends QrDataModulePainter {
  const _InsetModule();

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    canvas.drawRect(
      module.bounds.deflate(module.bounds.width * 0.1),
      Paint()..color = module.color,
    );
  }
}

/// A user made eye: an octagon-like frame made of one thick line.
class _ThickLineEye extends QrEyePainter {
  const _ThickLineEye();

  @override
  void paint(Canvas canvas, QrEyeGeometry eye) {
    final m = eye.moduleSize;
    canvas.drawRect(
      eye.bounds.deflate(m / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = m
        ..color = eye.color,
    );
    canvas.drawRect(eye.dotBounds, Paint()..color = eye.dotColor);
  }
}

/// Paints the light modules, to check that it is asked to.
class _LightModules extends QrDataModulePainter {
  _LightModules(this.calls);

  final List<bool> calls;

  @override
  bool get paintsLightModules => true;

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    calls.add(module.isDark);
    if (module.isDark) {
      canvas.drawRect(module.bounds, Paint()..color = module.color);
    }
  }
}

Widget _code({
  QrEyeStyle eyeStyle = const QrEyeStyle(),
  QrDataModuleStyle dataModuleStyle = const QrDataModuleStyle(),
  bool gapless = true,
}) => QrImageView(
  data: _data,
  size: 240,
  eyeStyle: eyeStyle,
  dataModuleStyle: dataModuleStyle,
  gapless: gapless,
);

Future<void> _golden(WidgetTester tester, Widget code, String name) async {
  await tester.pumpWidget(
    TestApp(
      home: Center(child: RepaintBoundary(child: code)),
    ),
  );
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('./.golden/$name.png'),
  );
}

void main() {
  group('eye painters', () {
    testWidgets('rounded square eyes', (tester) async {
      final widget = _code(
        eyeStyle: const QrEyeStyle(
          painter: QrEyePainter.square(borderRadius: 14),
        ),
      );
      await _golden(tester, widget, 'shapes_eye_rounded');
      expect(decodeQr(await renderWidget(tester, widget)), _data);
    });

    testWidgets('circle eyes', (tester) async {
      final widget = _code(
        eyeStyle: const QrEyeStyle(painter: QrEyePainter.circle()),
      );
      await _golden(tester, widget, 'shapes_eye_circle');
      expect(decodeQr(await renderWidget(tester, widget)), _data);
    });

    testWidgets('are the same as the QrEyeShape ones', (tester) async {
      Future<Rendered> render(QrEyeStyle style) =>
          renderWidget(tester, _code(eyeStyle: style));
      final shape = await render(const QrEyeStyle(eyeShape: QrEyeShape.circle));
      final painter = await render(
        const QrEyeStyle(painter: QrEyePainter.circle()),
      );
      expect(painter.rgba, shape.rgba);
      final rounded = await render(const QrEyeStyle(borderRadius: 14));
      final roundedPainter = await render(
        const QrEyeStyle(painter: QrEyePainter.square(borderRadius: 14)),
      );
      expect(roundedPainter.rgba, rounded.rgba);
    });

    testWidgets('a custom eye painter is used, with the eye color', (
      tester,
    ) async {
      final widget = _code(
        eyeStyle: const QrEyeStyle(color: _blue, painter: _ThickLineEye()),
      );
      await _golden(tester, widget, 'shapes_eye_custom');
      expect(decodeQr(await renderWidget(tester, widget)), _data);
    });

    testWidgets('the painter replaces eyeShape', (tester) async {
      final both = await renderWidget(
        tester,
        _code(
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.circle,
            painter: QrEyePainter.square(),
          ),
        ),
      );
      final onlyPainter = await renderWidget(
        tester,
        _code(eyeStyle: const QrEyeStyle(painter: QrEyePainter.square())),
      );
      expect(both.rgba, onlyPainter.rgba);
    });
  });

  group('data module painters', () {
    testWidgets('rounded modules, joined', (tester) async {
      final widget = _code(
        dataModuleStyle: const QrDataModuleStyle(
          painter: QrDataModulePainter.rounded(borderRadius: 5),
        ),
      );
      await _golden(tester, widget, 'shapes_module_rounded_joined');
      expect(decodeQr(await renderWidget(tester, widget)), _data);
    });

    testWidgets('rounded modules, not joined', (tester) async {
      final widget = _code(
        gapless: false,
        dataModuleStyle: const QrDataModuleStyle(
          painter: QrDataModulePainter.rounded(borderRadius: 4, joined: false),
        ),
      );
      await _golden(tester, widget, 'shapes_module_rounded_separate');
      expect(decodeQr(await renderWidget(tester, widget)), _data);
    });

    testWidgets('circle and square modules match the shapes', (tester) async {
      Future<Rendered> render(QrDataModuleStyle style) =>
          renderWidget(tester, _code(gapless: false, dataModuleStyle: style));
      final circle = await render(
        const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle),
      );
      final circlePainter = await render(
        const QrDataModuleStyle(painter: QrDataModulePainter.circle()),
      );
      expect(circlePainter.rgba, circle.rgba);
      final square = await render(const QrDataModuleStyle());
      final squarePainter = await render(
        const QrDataModuleStyle(painter: QrDataModulePainter.square()),
      );
      expect(squarePainter.rgba, square.rgba);
    });

    testWidgets('a custom module painter is used, with the module color', (
      tester,
    ) async {
      final widget = _code(
        dataModuleStyle: const QrDataModuleStyle(
          color: _blue,
          painter: _InsetModule(),
        ),
      );
      await _golden(tester, widget, 'shapes_module_custom');
      expect(decodeQr(await renderWidget(tester, widget)), _data);
    });

    testWidgets('light modules are only painted when asked for', (
      tester,
    ) async {
      final calls = <bool>[];
      await renderWidget(
        tester,
        _code(
          dataModuleStyle: QrDataModuleStyle(painter: _LightModules(calls)),
        ),
      );
      expect(calls, contains(true));
      expect(calls, contains(false));
      final qr = QrImage(QrValidator.validate(data: _data).qrCode!);
      // Every module except the three eyes (49 modules each) is painted.
      expect(calls.length, qr.moduleCount * qr.moduleCount - 3 * 49);
    });

    testWidgets('neighbours of a module are known', (tester) async {
      final seen = <String>{};
      await renderWidget(
        tester,
        QrImageView(
          data: 'ab',
          size: 100,
          dataModuleStyle: QrDataModuleStyle(painter: _Probe(seen)),
        ),
      );
      expect(seen, contains('outside is light'));
      expect(seen, contains('inside matches'));
    });
  });

  testWidgets('styles with different painters are different', (tester) async {
    expect(
      const QrEyeStyle(painter: QrEyePainter.circle()),
      isNot(const QrEyeStyle()),
    );
    expect(
      const QrEyeStyle(painter: QrEyePainter.square(borderRadius: 3)),
      const QrEyeStyle(painter: QrEyePainter.square(borderRadius: 3)),
    );
    expect(
      const QrDataModuleStyle(painter: QrDataModulePainter.circle()),
      isNot(const QrDataModuleStyle()),
    );
    expect(
      const QrDataModuleStyle(borderRadius: 2),
      isNot(const QrDataModuleStyle(borderRadius: 3)),
    );
  });
}

/// Checks the answers of [QrDataModuleGeometry.isDarkAt].
class _Probe extends QrDataModulePainter {
  _Probe(this.seen);

  final Set<String> seen;
  late final QrImage _image = QrImage(QrValidator.validate(data: 'ab').qrCode!);

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    final last = module.moduleCount - 1;
    if (module.row == 0 && module.isDarkTop) {
      fail('Above the first row is outside of the code');
    }
    if (module.column == last && module.isDarkRight) {
      fail('Right of the last column is outside of the code');
    }
    seen.add('outside is light');
    if (module.row > 0 &&
        module.isDarkTop == _image.isDark(module.row - 1, module.column)) {
      seen.add('inside matches');
    }
  }
}
