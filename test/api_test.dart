// Tests of the public API that code written for qr_flutter 4.1.0 relies on,
// of the errors that are reported to the user, and of binary data.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';

import 'support/app.dart';
import 'support/decode.dart';
import 'support/render.dart';

/// Whether two codes have the same modules.
bool _sameModules(QrCode a, QrCode b) {
  final x = QrImage(a);
  final y = QrImage(b);
  if (x.moduleCount != y.moduleCount) {
    return false;
  }
  for (var row = 0; row < x.moduleCount; row++) {
    for (var col = 0; col < x.moduleCount; col++) {
      if (x.isDark(row, col) != y.isDark(row, col)) {
        return false;
      }
    }
  }
  return true;
}

void main() {
  group('the API of qr_flutter 4.1.0', () {
    test('error correction levels are the same numbers', () {
      expect(QrErrorCorrectLevel.M, 0);
      expect(QrErrorCorrectLevel.L, 1);
      expect(QrErrorCorrectLevel.H, 2);
      expect(QrErrorCorrectLevel.Q, 3);
      expect(QrErrorCorrectLevel.levels, [1, 0, 3, 2]);
      expect(QrErrorCorrectLevel.getName(QrErrorCorrectLevel.H), 'High');
    });

    test('QrCode can be made and filled like before', () {
      final qr = QrCode(4, QrErrorCorrectLevel.M)..addData('hello');
      expect(qr.typeNumber, 4);
      expect(qr.errorCorrectLevel, QrErrorCorrectLevel.M);
      expect(qr.moduleCount, 33);
      final image = QrImage(qr);
      expect(image.moduleCount, 33);
      expect(image.typeNumber, 4);
      expect(image.errorCorrectLevel, QrErrorCorrectLevel.M);
      expect(image.maskPattern, inInclusiveRange(0, 7));
      expect(QrImage.withMaskPattern(qr, 3).maskPattern, 3);
    });

    test('QrCode.fromData chooses the smallest version', () {
      final small = QrCode.fromData(
        data: 'a',
        errorCorrectLevel: QrErrorCorrectLevel.L,
      );
      expect(small.typeNumber, 1);
      final big = QrCode.fromData(
        data: 'a' * 500,
        errorCorrectLevel: QrErrorCorrectLevel.H,
      );
      expect(big.typeNumber, greaterThan(15));
    });

    test('data can be added in several modes', () {
      final qr = QrCode(5, QrErrorCorrectLevel.L)
        ..addNumeric('0123456789')
        ..addAlphaNumeric('HELLO WORLD')
        ..addData('and text');
      expect(QrImage(qr).moduleCount, 37);
    });

    test('wrong versions and levels are reported', () {
      expect(() => QrCode(0, QrErrorCorrectLevel.L), throwsRangeError);
      expect(() => QrCode(41, QrErrorCorrectLevel.L), throwsRangeError);
      expect(() => QrCode(1, 9), throwsRangeError);
      expect(
        () => QrPainter(data: 'a', version: 41),
        throwsA(
          anyOf(isA<AssertionError>(), isA<QrUnsupportedVersionException>()),
        ),
      );
    });

    test('data that is too long throws InputTooLongException', () {
      final qr = QrCode(1, QrErrorCorrectLevel.L)..addData('a' * 100);
      expect(
        () => QrImage(qr),
        throwsA(
          isA<InputTooLongException>()
              .having((e) => e.providedInput, 'providedInput', 800)
              .having((e) => e.inputLimit, 'inputLimit', greaterThan(0))
              .having((e) => e.inputLimit, 'inputLimit', lessThan(800)),
        ),
      );
      expect(
        () => QrCode.fromData(
          data: 'a' * 4000,
          errorCorrectLevel: QrErrorCorrectLevel.H,
        ),
        throwsA(isA<InputTooLongException>()),
      );
    });

    test('QrValidator reports the status', () {
      expect(QrValidator.validate(data: 'hi').status, QrValidationStatus.valid);
      final tooLong = QrValidator.validate(data: 'a' * 100, version: 1);
      expect(tooLong.status, QrValidationStatus.contentTooLong);
      expect(tooLong.isValid, isFalse);
      expect(tooLong.qrCode, isNull);
      expect(tooLong.error, isA<InputTooLongException>());
    });

    test('QrPainter and QrPainter.withQr throw for data that is too long', () {
      expect(
        () => QrPainter(data: 'a' * 100, version: 1),
        throwsA(isA<InputTooLongException>()),
      );
      // As in qr_flutter 4.1.0, withQr fails in the constructor (not later,
      // when the code is painted) so a try/catch around it works.
      final qr = QrCode(1, QrErrorCorrectLevel.L)..addData('a' * 200);
      expect(
        () => QrPainter.withQr(qr: qr),
        throwsA(
          isA<InputTooLongException>()
              .having((e) => e.providedInput, 'providedInput', 1600)
              .having((e) => e.inputLimit, 'inputLimit', greaterThan(0)),
        ),
      );
    });

    test('a QrCode that gets more data is made again', () {
      final qr = QrCode(3, QrErrorCorrectLevel.M)..addData('one');
      final first = QrImage(qr);
      qr.addData(' and a lot more data than before');
      final second = QrImage(qr);
      List<bool> modules(QrImage image) => [
        for (var r = 0; r < image.moduleCount; r++)
          for (var c = 0; c < image.moduleCount; c++) image.isDark(r, c),
      ];
      expect(modules(second), isNot(modules(first)));
      // Asking again gives the same picture.
      expect(modules(QrImage(qr)), modules(second));
    });
  });

  group('errors are shown with errorStateBuilder', () {
    Future<void> pump(WidgetTester tester, Widget child) {
      return tester.pumpWidget(TestApp(home: Center(child: child)));
    }

    Widget error(BuildContext context, Object? e) =>
        Text(e.runtimeType.toString(), textDirection: TextDirection.ltr);

    testWidgets('data too long for the version (upstream #213, #229)', (
      tester,
    ) async {
      await pump(
        tester,
        QrImageView(
          data: 'a' * 100,
          version: 1,
          size: 100,
          errorStateBuilder: error,
        ),
      );
      expect(find.text('InputTooLongException'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('data too long for every version', (tester) async {
      await pump(
        tester,
        QrImageView(data: 'a' * 4000, size: 100, errorStateBuilder: error),
      );
      expect(find.text('InputTooLongException'), findsOneWidget);
    });

    testWidgets('a QrCode that is too long, from QrImageView.withQr', (
      tester,
    ) async {
      final qr = QrCode(1, QrErrorCorrectLevel.L)..addData('a' * 100);
      await pump(
        tester,
        QrImageView.withQr(qr: qr, size: 100, errorStateBuilder: error),
      );
      expect(find.text('InputTooLongException'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('binary data that is too long', (tester) async {
      await pump(
        tester,
        QrImageView.fromBytes(
          data: Uint8List(100),
          version: 1,
          size: 100,
          errorStateBuilder: error,
        ),
      );
      expect(find.text('InputTooLongException'), findsOneWidget);
    });

    testWidgets('without errorStateBuilder nothing is shown', (tester) async {
      await pump(tester, QrImageView(data: 'a' * 100, version: 1, size: 100));
      expect(find.byType(CustomPaint), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('binary data (upstream #206)', () {
    test('has the same modules as text with the same bytes', () {
      const text = 'héllo wörld ✓';
      final fromText = QrCode.fromData(
        data: text,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final fromBytes = QrCode.fromUint8List(
        data: Uint8List.fromList(utf8.encode(text)),
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      expect(_sameModules(fromText, fromBytes), isTrue);
    });

    test('bytes that are not text can be stored', () {
      final bytes = Uint8List.fromList(List.generate(200, (i) => i + 55));
      final qr = QrCode.fromUint8List(
        data: bytes,
        errorCorrectLevel: QrErrorCorrectLevel.L,
      );
      expect(QrImage(qr).moduleCount, greaterThan(21));
      final result = QrValidator.validateBytes(data: bytes, version: 15);
      expect(result.isValid, isTrue);
      expect(result.qrCode!.typeNumber, 15);
      expect(
        QrValidator.validateBytes(data: bytes, version: 2).status,
        QrValidationStatus.contentTooLong,
      );
    });

    test('a view of a part of a buffer uses only that part', () {
      final buffer = Uint8List.fromList(utf8.encode('xxhelloxx'));
      final part = Uint8List.sublistView(buffer, 2, 7);
      final fromPart = QrValidator.validateBytes(data: part, version: 2);
      final fromText = QrValidator.validate(data: 'hello', version: 2);
      expect(_sameModules(fromPart.qrCode!, fromText.qrCode!), isTrue);
    });

    testWidgets('QrImageView.fromBytes can be read by a scanner', (
      tester,
    ) async {
      const text = 'Binary data, as bytes';
      final picture = await renderWidget(
        tester,
        QrImageView.fromBytes(
          data: Uint8List.fromList(utf8.encode(text)),
          size: 200,
        ),
      );
      expect(decodeQr(picture), text);
    });
  });

  group('layout', () {
    testWidgets('a code with a size fits in a Column (upstream #214)', (
      tester,
    ) async {
      await tester.pumpWidget(
        TestApp(
          home: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              QrImageView(data: 'abc', size: 100),
              const Text('Some text', textDirection: TextDirection.ltr),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(QrImageView)), const Size(100, 100));
    });

    testWidgets('without a size the code is as wide as the space it has', (
      tester,
    ) async {
      // This is what overflowed in upstream #214, and it is the intended
      // behavior, not a bug: in a Column the height is not limited, so the
      // code is a square as wide as the Column (800 in a test, more than the
      // 600 of the test screen). Set `size` to avoid it.
      await tester.pumpWidget(
        TestApp(
          home: Column(children: [QrImageView(data: 'abc')]),
        ),
      );
      expect(tester.getSize(find.byType(QrImageView)), const Size(800, 800));
      expect(tester.takeException(), isA<FlutterError>());
    });

    testWidgets('the code fills its container to the last pixel', (
      tester,
    ) async {
      // 33 modules in 100 pixels is not a whole number of pixels per module.
      final picture = await renderWidget(
        tester,
        QrImageView(
          data: 'a' * 40,
          version: 4,
          size: 100,
          padding: EdgeInsets.zero,
        ),
      );
      int alphaAt(int x, int y) => picture.rgba[(y * 100 + x) * 4 + 3];
      // The corners of the three eyes are dark right at the edge, and nothing
      // is painted outside (there is no pixel outside to check, so the code
      // must also be readable: it was cut before).
      expect(alphaAt(0, 0), 255);
      expect(alphaAt(99, 0), 255);
      expect(alphaAt(0, 99), 255);
      expect(decodeQr(picture), 'a' * 40);
    });
  });
}
