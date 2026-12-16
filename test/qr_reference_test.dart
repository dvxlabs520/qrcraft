// Checks the QR matrices that qrcraft produces against an independent
// implementation: the encoder of zxing2 (a Dart port of ZXing).
//
// For every version (1-40) and error correction level, the modules must be the
// same ones that ZXing produces for the same data, version, level and mask.
// This covers the data encoding, the Reed-Solomon codes, the format and the
// version information.

import 'package:flutter_test/flutter_test.dart';
import 'package:qrcraft/qrcraft.dart';
import 'package:zxing2/qrcode.dart' as zxing;

final _levels = <int, zxing.ErrorCorrectionLevel>{
  QrErrorCorrectLevel.L: zxing.ErrorCorrectionLevel.l,
  QrErrorCorrectLevel.M: zxing.ErrorCorrectionLevel.m,
  QrErrorCorrectLevel.Q: zxing.ErrorCorrectionLevel.q,
  QrErrorCorrectLevel.H: zxing.ErrorCorrectionLevel.h,
};

/// Lowercase text, so both encoders choose the byte mode.
String _text(int length, int seed) => List.generate(
  length,
  (i) => String.fromCharCode(97 + (i * 7 + seed) % 26),
).join();

void main() {
  for (final entry in _levels.entries) {
    final level = entry.key;
    test(
      'same modules as ZXing, level ${QrErrorCorrectLevel.getName(level)}',
      () {
        for (var version = 1; version <= 40; version++) {
          // The longest text that still fits in this version.
          var length = 1;
          while (QrValidator.validate(
            data: _text(length + 1, version),
            version: version,
            errorCorrectionLevel: level,
          ).isValid) {
            length++;
          }
          for (final size in {1, length ~/ 2 + 1, length}) {
            final data = _text(size, version);
            final qrCode = QrValidator.validate(
              data: data,
              version: version,
              errorCorrectionLevel: level,
            ).qrCode!;
            final reference = zxing.Encoder.encode(
              data,
              entry.value,
              hints: zxing.EncodeHints()
                ..put(zxing.EncodeHintType.qrVersion, version),
            );
            final matrix = reference.matrix!;
            final image = QrImage.withMaskPattern(
              qrCode,
              reference.maskPattern,
            );
            expect(image.moduleCount, matrix.width);
            var different = 0;
            for (var y = 0; y < image.moduleCount; y++) {
              for (var x = 0; x < image.moduleCount; x++) {
                if (image.isDark(y, x) != (matrix.get(x, y) == 1)) different++;
              }
            }
            expect(
              different,
              0,
              reason:
                  'version $version, level '
                  '${QrErrorCorrectLevel.getName(level)}, $size characters',
            );
          }
        }
      },
    );
  }
}
