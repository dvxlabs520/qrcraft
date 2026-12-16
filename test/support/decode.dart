import 'dart:typed_data';

import 'package:zxing2/qrcode.dart';

import 'render.dart';

// Limits of zxing2 0.2.4, the reader used by the tests. They are limits of the
// reader, not of the pictures that qrcraft makes:
//
// - Text that is not ASCII (UTF-8 without an ECI header) comes out of
//   `Result.text` with replacement characters, because zxing2 does not guess
//   UTF-8. The bytes in the code are right. Compare the bytes
//   ([decodeQrBytes]) and not the text for such data.
// - A dense version 40 code (about 2300 characters or more) at 6 pixels per
//   module may not be read at all, or may throw an ArgumentError. The same code
//   at 8 pixels per module is read. The encoder of zxing2 has the same problem
//   with its own codes. For dense codes compare the matrix with a reference
//   encoder (test/qr_reference_test.dart) or use bigger modules.

/// Reads the QR code in [picture] with a pure Dart decoder (zxing2).
///
/// Transparent pixels are drawn over white, as on a white page. Returns the
/// text of the code, or `null` if no code could be read.
String? decodeQr(Rendered picture) => _decode(picture)?.text;

Result? _decode(Rendered picture) {
  final pixels = Int32List(picture.width * picture.height);
  for (var i = 0; i < pixels.length; i++) {
    final alpha = picture.rgba[i * 4 + 3];
    int over(int channel) => (channel * alpha + 255 * (255 - alpha)) ~/ 255;
    final r = over(picture.rgba[i * 4]);
    final g = over(picture.rgba[i * 4 + 1]);
    final b = over(picture.rgba[i * 4 + 2]);
    pixels[i] = 0xFF000000 | (r << 16) | (g << 8) | b;
  }
  final source = RGBLuminanceSource(picture.width, picture.height, pixels);
  final bitmap = BinaryBitmap(HybridBinarizer(source));
  try {
    return QRCodeReader().decode(bitmap);
  } on ReaderException {
    return null;
  }
}

/// Reads the QR code in [picture] and returns the bytes of its data, or `null`
/// if no code could be read. Use it instead of [decodeQr] for data that is not
/// plain ASCII (see the notes at the top of this file).
Uint8List? decodeQrBytes(Rendered picture) {
  final result = _decode(picture);
  final segments = result?.resultMetadata[ResultMetadataType.byteSegments];
  if (segments == null) {
    return null;
  }
  final bytes = BytesBuilder();
  for (final segment in segments as List<Int8List>) {
    bytes.add(
      segment.buffer.asUint8List(segment.offsetInBytes, segment.length),
    );
  }
  return bytes.takeBytes();
}
