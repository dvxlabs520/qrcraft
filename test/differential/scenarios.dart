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
    this.maxDifferentRatio = 0,
    this.grid,
    this.lightColor,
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

  /// For a documented difference: the biggest share (0-1) of the pixels that
  /// may differ from the original.
  final double maxDifferentRatio;

  /// Where the modules are, for a documented difference. When it is given, the
  /// middle of every module must have the same color as in the original (the
  /// modules that moved by a fraction of a pixel must not change color), and
  /// the pixels that differ must be next to an edge, no further away than the
  /// modules moved.
  final ScenarioGrid? grid;

  /// The color that the middle of the light modules has to show in qrcraft
  /// when it is not the one of the original picture.
  final Color? lightColor;
}

/// The layout of a code of a scenario: a square widget of [side] logical
/// pixels with [padding] on every side.
class ScenarioGrid {
  const ScenarioGrid({
    required this.side,
    this.padding = 10,
    this.gapless = true,
    this.version = QrVersions.auto,
    this.level = QrErrorCorrectLevel.L,
  });

  final double side;
  final double padding;
  final bool gapless;
  final int version;
  final int level;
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

const String _sliver =
    'The modules next to the clean area (safeArea) are no longer made half a '
    'pixel bigger towards it, so no half transparent line of pixels is left '
    'on the edge of the clean area. The logo, the clean area and the rest of '
    'the code are the same.';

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
  Scenario(
    'not_gapless',
    () {
      final size = _fit(_data, gapless: false);
      return QrImageView(data: _data, size: size, gapless: false);
    },
    data: _data,
    tolerance: 1,
  ),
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

  // -- New API that works as in the original ---------------------------------
  Scenario(
    'safe_area_rect',
    () => _withLogo(const QrEmbeddedImageStyle(safeArea: true)),
    data: _logoData,
    logo: true,
    intentionalDifference: _sliver,
    grid: _logoGrid(),
    maxDifferentRatio: 0.001,
  ),
  Scenario(
    'safe_area_not_gapless',
    () => _withLogo(
      const QrEmbeddedImageStyle(safeArea: true, safeAreaMultiplier: 1.3),
      gapless: false,
    ),
    data: _logoData,
    logo: true,
    tolerance: 1,
  ),
  Scenario(
    'safe_area_square_shape',
    () => _withLogo(
      const QrEmbeddedImageStyle(
        safeArea: true,
        embeddedImageShape: EmbeddedImageShape.square,
        shapeColor: Color(0xFFFFEEAA),
      ),
    ),
    data: _logoData,
    logo: true,
    intentionalDifference: _sliver,
    grid: _logoGrid(),
    maxDifferentRatio: 0.001,
  ),
  Scenario(
    'safe_area_rounded_shape',
    () => _withLogo(
      const QrEmbeddedImageStyle(
        safeArea: true,
        embeddedImageShape: EmbeddedImageShape.square,
        shapeColor: Color(0xFFFFEEAA),
        borderRadius: 8,
      ),
    ),
    data: _logoData,
    logo: true,
    intentionalDifference: _sliver,
    grid: _logoGrid(),
    maxDifferentRatio: 0.001,
  ),
  Scenario(
    'safe_area_circle_shape',
    () => _withLogo(
      const QrEmbeddedImageStyle(
        safeArea: true,
        embeddedImageShape: EmbeddedImageShape.circle,
        shapeColor: Color(0xFFFFEEAA),
      ),
    ),
    data: _logoData,
    logo: true,
    intentionalDifference: _sliver,
    grid: _logoGrid(),
    maxDifferentRatio: 0.001,
  ),
  Scenario(
    'utf8',
    () {
      final size = _fit(_utf8);
      return QrImageView(data: _utf8, size: size);
    },
    data: _utf8,
    decodable: false,
  ),
  Scenario('numeric_alpha', () {
    final size = 33 * 8.0 + 20;
    return QrImageView.withQr(
      qr: QrCode(4, QrErrorCorrectLevel.M)
        ..addNumeric('0123456789012345')
        ..addAlphaNumeric('HELLO WORLD'),
      size: size,
    );
  }, data: '0123456789012345HELLO WORLD'),

  // -- Documented differences -----------------------------------------------
  // The pictures are not the same, but the middle of every module has the same
  // color as in the original, and the pixels that change are next to an edge
  // (see Scenario.grid). maxDifferentRatio is the measured share plus a margin.
  Scenario(
    'rounding_default_200',
    () => QrImageView(data: _data, size: 200),
    data: _data,
    intentionalDifference: _rounding,
    grid: const ScenarioGrid(side: 200),
    maxDifferentRatio: 0.26,
  ),
  Scenario(
    'rounding_not_gapless_200',
    () => QrImageView(data: _data, size: 200, gapless: false),
    data: _data,
    intentionalDifference: _rounding,
    grid: const ScenarioGrid(side: 200, gapless: false),
    maxDifferentRatio: 0.18,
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
    grid: const ScenarioGrid(side: 300, padding: 0),
    maxDifferentRatio: 0.23,
  ),
  Scenario(
    'rounding_overflow_version_40',
    () => QrImageView(data: _long, size: 300, padding: EdgeInsets.zero),
    // The original paints outside the widget (and so cuts the code): it is
    // not a reference for what is correct, and is not expected to decode.
    data: _long,
    intentionalDifference: _rounding,
    grid: const ScenarioGrid(side: 300, padding: 0),
    maxDifferentRatio: 0.85,
  ),
  Scenario(
    'rounding_25_modules_240',
    // 25 modules in 220 pixels: 8.8 pixels each, which the original rounded
    // to 9 and so made the code 5 pixels bigger than its space.
    () => QrImageView(data: _data25, size: 240),
    data: _data25,
    intentionalDifference: _rounding,
    grid: const ScenarioGrid(side: 240),
    maxDifferentRatio: 0.23,
  ),

  // The area of the code is not square (a margin on one side only): the
  // original draws the code at the top and the logo in the middle of the whole
  // area. qrcraft centers the code, and the logo over it.
  Scenario(
    'logo_asymmetric_padding',
    () => QrImageView(
      data: _logoData,
      size: 240,
      padding: const EdgeInsets.only(left: 60, top: 10, right: 10, bottom: 10),
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      embeddedImage: FileImage(File(logoPath)),
      embeddedImageStyle: const QrEmbeddedImageStyle(safeArea: true),
    ),
    data: _logoData,
    logo: true,
    intentionalDifference:
        'The code is centered in an area that is not square, and the logo and '
        'its clean area are placed over the code.',
    maxDifferentRatio: 0.6,
  ),
  Scenario(
    'empty_color',
    () {
      final size = _fit(_paintData, padding: 0);
      return CustomPaint(
        size: Size(size, size),
        painter: QrPainter(
          data: _paintData,
          version: QrVersions.auto,
          gapless: true,
          emptyColor: const Color(0xFFFFDD66),
        ),
      );
    },
    data: _paintData,
    intentionalDifference:
        'emptyColor paints the light modules and the ring inside the eyes. The '
        'original ignored it (upstream issue #210).',
    grid: ScenarioGrid(side: _fit(_paintData, padding: 0), padding: 0),
    lightColor: const Color(0xFFFFDD66),
    maxDifferentRatio: 0.6,
  ),
];

const String _logoData = 'This is a a qr code with a logo';
const String _utf8 = 'Pago 12,50 € · cañón ✓';
// 25 modules (version 2) at level L.
const String _data25 = 'a version two code a';

ScenarioGrid _logoGrid() => ScenarioGrid(
  side: _fit(_logoData, level: QrErrorCorrectLevel.H),
  level: QrErrorCorrectLevel.H,
);

Widget _withLogo(QrEmbeddedImageStyle style, {bool gapless = true}) {
  // The clean area hides a lot of modules, so the level is the highest.
  final size = _fit(_logoData, gapless: gapless, level: QrErrorCorrectLevel.H);
  return QrImageView(
    data: _logoData,
    size: size,
    gapless: gapless,
    errorCorrectionLevel: QrErrorCorrectLevel.H,
    embeddedImage: FileImage(File(logoPath)),
    embeddedImageStyle: style,
  );
}
