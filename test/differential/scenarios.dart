// Inputs shared by the differential test. This file only uses API that is
// the same in `qr_flutter` 4.1.0 and in qrcraft: `tool/update_baseline.sh`
// copies it to a checkout of the original package (changing only the import)
// to render the reference pictures.

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:qrcraft/qrcraft.dart';

/// The logo used by the scenarios that embed an image.
const String logoPath = 'test/.images/logo_yakka.png';

/// One input to render with the original package and with qrcraft.
class Scenario {
  const Scenario(
    this.name,
    this.build, {
    required this.data,
    this.logo = false,
    this.decodable = true,
    this.intentionalDifference,
    this.tolerance = 0,
  });

  /// File name (without extension) of the reference picture.
  final String name;

  /// Creates the widget to render.
  final Widget Function() build;

  /// The text that a QR reader is expected to find in the picture.
  final String data;

  /// Whether the scenario needs [logoPath] to be loaded.
  final bool logo;

  /// Whether a QR reader is expected to read the result.
  final bool decodable;

  /// Why qrcraft is expected to render something different from the original.
  /// `null` means that the pixels must be identical.
  final String? intentionalDifference;

  /// The biggest difference in one color channel (0-255) that is accepted in
  /// a pixel of a scenario that has to be identical. It is only used where the
  /// anti-aliasing of an edge that is not on a whole pixel is not exactly the
  /// same.
  final int tolerance;
}

const String _data = 'This is a test image';
final String _long = List.generate(
  1200,
  (i) => String.fromCharCode(97 + (i * 7 + 5) % 26),
).join();
const String _paintData = 'The painter is this thing';

int _modules(String data, {int version = QrVersions.auto, int level = 1}) =>
    QrValidator.validate(
      data: data,
      version: version,
      errorCorrectionLevel: level,
    ).qrCode!.moduleCount;

/// A widget size for which every module is exactly [module] logical pixels
/// big (plus the padding), so no rounding is involved.
double _fit(
  String data, {
  double module = 8,
  double padding = 10,
  bool gapless = true,
  int version = QrVersions.auto,
  int level = QrErrorCorrectLevel.L,
}) {
  final n = _modules(data, version: version, level: level);
  final gaps = gapless ? 0 : (n - 1) * 0.25;
  return n * module + gaps + 2 * padding;
}

const String _rounding =
    'The module size is no longer rounded to half a pixel '
    '(upstream issues #104, #182 and #194): the code fills the available '
    'space exactly and can no longer overflow the widget.';

final List<Scenario> scenarios = <Scenario>[
  // -- Pixel identical -------------------------------------------------------
  Scenario('default', () {
    final size = _fit(_data);
    return SizedBox(
      width: size,
      height: size,
      child: QrImageView(data: _data, size: size),
    );
  }, data: _data),
  Scenario('not_gapless', () {
    final size = _fit(_data, gapless: false);
    return QrImageView(data: _data, size: size, gapless: false);
  }, data: _data, tolerance: 1),
  Scenario('background_white', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      backgroundColor: const Color(0xFFFFFFFF),
    );
  }, data: _data),
  Scenario('foreground_red', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      // ignore: deprecated_member_use
      foregroundColor: const Color(0xFFFF0000),
    );
  }, data: _data),
  Scenario('eye_circle', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.circle,
        color: Color(0xFF00AA00),
      ),
    );
  }, data: _data),
  Scenario('module_circle', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.circle,
        color: Color(0xFF0000FF),
      ),
    );
  }, data: _data),
  Scenario('eye_and_module_circle', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.circle,
        color: Color(0xFF00AA00),
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.circle,
        color: Color(0xFF0000FF),
      ),
    );
  }, data: _data),
  Scenario('eye_and_module_circle_not_gapless', () {
    final size = _fit(_data, gapless: false);
    return QrImageView(
      data: _data,
      size: size,
      gapless: false,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.circle,
      ),
    );
  }, data: _data),
  Scenario('module_border_radius', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      dataModuleStyle: const QrDataModuleStyle(
        borderRadius: 4,
        roundedOutsideCorners: true,
        outsideBorderRadius: 3,
      ),
    );
  }, data: _data),
  Scenario('eye_border_radius', () {
    final size = _fit(_data);
    return QrImageView(
      data: _data,
      size: size,
      eyeStyle: const QrEyeStyle(borderRadius: 6),
    );
  }, data: _data),
  Scenario('level_high_version_10', () {
    final size = _fit(
      _data,
      version: 10,
      level: QrErrorCorrectLevel.H,
      module: 6,
    );
    return QrImageView(
      data: _data,
      size: size,
      version: 10,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
    );
  }, data: _data),
  Scenario('version_40', () {
    final size = _fit(_long, module: 6, padding: 20);
    return QrImageView(
      data: _long,
      size: size,
      padding: const EdgeInsets.all(20),
    );
  }, data: _long),
  Scenario('padding_12', () {
    final size = _fit(_data, padding: 12);
    return QrImageView(
      data: _data,
      size: size,
      padding: const EdgeInsets.all(12),
    );
  }, data: _data),
  Scenario('with_qr', () {
    final size = _fit(_data);
    return QrImageView.withQr(
      qr: QrCode.fromData(
        data: _data,
        errorCorrectLevel: QrErrorCorrectLevel.L,
      ),
      size: size,
    );
  }, data: _data),
  Scenario('painter', () {
    final size = _fit(_paintData, padding: 0);
    return CustomPaint(
      size: Size(size, size),
      painter: QrPainter(
        data: _paintData,
        version: QrVersions.auto,
        gapless: true,
      ),
    );
  }, data: _paintData),
  Scenario('painter_not_gapless_circles', () {
    final size = _fit(_paintData, padding: 0, gapless: false);
    return CustomPaint(
      size: Size(size, size),
      painter: QrPainter(
        data: _paintData,
        version: QrVersions.auto,
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.circle,
          color: Color(0xFF223344),
        ),
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.circle,
          color: Color(0xFF223344),
        ),
      ),
    );
  }, data: _paintData),
  Scenario(
    'logo',
    () {
      const data = 'This is a a qr code with a logo';
      final size = _fit(data);
      return QrImageView(
        data: data,
        size: size,
        embeddedImage: FileImage(File(logoPath)),
      );
    },
    data: 'This is a a qr code with a logo',
    logo: true,
  ),

  // -- Documented differences -----------------------------------------------
  Scenario(
    'rounding_default_200',
    () => QrImageView(data: _data, size: 200),
    data: _data,
    intentionalDifference: _rounding,
  ),
  Scenario(
    'rounding_not_gapless_200',
    () => QrImageView(data: _data, size: 200, gapless: false),
    data: _data,
    intentionalDifference: _rounding,
  ),
  Scenario(
    'rounding_no_padding_300',
    () => QrImageView(
      data: 'datadatadatadatadatadatadatadatadata',
      size: 300,
      padding: EdgeInsets.zero,
    ),
    data: 'datadatadatadatadatadatadatadatadata',
    intentionalDifference: _rounding,
  ),
  Scenario(
    'rounding_overflow_version_40',
    () => QrImageView(data: _long, size: 300, padding: EdgeInsets.zero),
    // The original paints outside the widget (and so cuts the code): it is
    // not a reference for what is correct, and is not expected to decode.
    data: _long,
    intentionalDifference: _rounding,
  ),
];
