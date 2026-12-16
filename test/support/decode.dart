import 'dart:typed_data';

import 'package:zxing2/qrcode.dart';

import 'render.dart';

/// Reads the QR code in [picture] with a pure Dart decoder (zxing2).
///
/// Transparent pixels are drawn over white, as on a white page. Returns the
/// text of the code, or `null` if no code could be read.
String? decodeQr(Rendered picture) {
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
    return QRCodeReader().decode(bitmap).text;
  } on ReaderException {
    return null;
  }
}
