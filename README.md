# qrcraft

Render QR codes in Flutter from text, bytes or a prebuilt code. Use a widget
for the screen, a painter for a canvas, or export a PNG without mounting a
widget. Style the cells, corner markers and center image independently.

qrcraft is a fork of [qr_flutter](https://github.com/theyakka/qr.flutter)
by Luke Freeman / the QR.Flutter authors, based on version 4.1.0.
See the [BSD-3-Clause license](LICENSE) and [contributor credits](CREDITS.md).

| Joined corners | Dots and tinted cells | Clipped logo |
| :---: | :---: | :---: |
| <img src="doc/gallery/gradient.png" width="164" alt="Navy to teal QR with rounded corners"> | <img src="doc/gallery/dots.png" width="164" alt="Plum dots and navy frames on pale pink cells"> | <img src="doc/gallery/logo.png" width="164" alt="Navy QR with an amber compass in a white cutout"> |

All three codes open [flutter.dev](https://flutter.dev). The
[example app](example/) lets you edit the content, compare six styles and
preview a PNG. Its [gallery test](example/tool/gallery_test.dart) exports
these images and reads them back at full size and preview size.

## Installation

Requires Flutter 3.47 or newer and Dart `^3.13.0`. qrcraft uses `qr` 4.x.

Add qrcraft to your app:

```sh
flutter pub add qrcraft
```

Or add it to your `pubspec.yaml` by hand and run `flutter pub get`:

```yaml
dependencies:
  qrcraft: ^1.0.0
```

## Migrating from qr_flutter

Replace the dependency as above and change the import:

```diff
-import 'package:qr_flutter/qr_flutter.dart';
+import 'package:qrcraft/qrcraft.dart';
```

For most code that is all. Some things in the API and in the pictures changed,
so check these if they apply to you:

- `QrBitBuffer` is no longer exported.
- `InputTooLongException` is thrown when the code is made
  (`QrCode.fromData`, `QrCode.fromUint8List`, `QrPainter.withQr`), and its `providedInput` and `inputLimit` are bits of
  data without headers, so they differ from 4.1.0. Use `QrValidator` instead
  of comparing the text of the exception.
- `QrValidator.validate` and `validateBytes` return `contentTooLong` when the
  data does not fit (4.1.0 answered `valid`).
- `QrImageView.padding` and `QrEmbeddedImageStyle.safeAreaPadding` are
  `EdgeInsetsGeometry`. Existing `EdgeInsets` values still work. To read a
  physical side, use `padding.resolve(Directionality.of(context)).left`.
- `QrImage.qrModules` and `QrCode.dataCache` are gone. Use `moduleCount` and
  `isDark(row, column)` to read the grid.
- `emptyColor` now paints the light modules and the ring of the eyes.
- Pictures can differ at the edges of the modules (the module size is no longer
  rounded), and a code in an area that is not square is now centred.

See the [changelog](CHANGELOG.md) for the full list.

## Show a QR code

Use these imports for the examples below. You only need `dart:typed_data`
for binary input and PNG export.

```dart
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:qrcraft/qrcraft.dart';
```

```dart
Widget ticket() => QrImageView(
  data: 'https://flutter.dev',
  size: 290,
  padding: const EdgeInsets.all(40),
  backgroundColor: const Color(0xffffffff),
  semanticsLabel: 'QR code for the Flutter website',
  errorStateBuilder: (context, error) => const Text('Try a shorter link.'),
);
```

### Keep it readable

- A **module** is one cell of the grid. Leave a blank border (the quiet
  zone) at least four modules wide on every side. For a square of side
  `s` and a grid with `n` modules per side, use `4 * s / (n + 8)` as the
  minimum uniform padding. A 290-wide view with 40 on each side works
  even for the smallest grid, 21 cells across. The default 10 is fixed.
- Use an opaque light background and dark modules. Check both ends of a
  gradient and any intermediate colors against the light cells. Keep the
  three corner markers (eyes) distinct.
- A logo replaces part of the code. Keep it small, start with error
  correction level `H`, and scan the final result at its intended size.
  Test again when the data, surface or print size changes.
- Give the QR a descriptive `semanticsLabel` and offer the link or text
  beside it so people can use it without a camera.

## Style the grid

### Rounded corners and gradients

```dart
Widget roundedCode() => QrImageView(
  data: 'https://flutter.dev',
  size: 290,
  padding: const EdgeInsets.all(40),
  backgroundColor: const Color(0xffffffff),
  gradient: const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff142d48), Color(0xff007161)],
  ),
  eyeStyle: const QrEyeStyle(
    painter: QrEyePainter.square(borderRadius: 8),
  ),
  dataModuleStyle: const QrDataModuleStyle(
    painter: QrDataModulePainter.rounded(borderRadius: 3, joined: true),
  ),
);
```

`joined: true` rounds exposed corners. Set it to `false` for separate
rounded tiles. The built-in painters also offer `.square()` and `.circle()`
for both eyes and modules. A painter takes over shape and corner geometry
from the style's shape and radius fields.

### Light cells and eye centers

```dart
Widget dottedCode() => QrImageView(
  data: 'https://flutter.dev',
  size: 290,
  padding: const EdgeInsets.all(40),
  backgroundColor: const Color(0xffffffff),
  emptyColor: const Color(0xfff6edf5),
  eyeStyle: const QrEyeStyle(
    gradient: LinearGradient(colors: [Color(0xff142d48), Color(0xff40204c)]),
    borderRadius: 8,
    eyeballStyle: QrEyeballStyle(
      shape: QrEyeShape.circle,
      color: Color(0xff802254),
    ),
  ),
  dataModuleStyle: const QrDataModuleStyle(
    painter: QrDataModulePainter.circle(),
    gradient: LinearGradient(colors: [Color(0xff802254), Color(0xff512442)]),
  ),
);
```

A style gradient overrides the global gradient, which overrides the style
color. A data gradient spans the matrix. An eye gradient restarts at each
frame. The center dot inherits the frame paint unless you set its own
`gradient` or `color`, in that order. A square dot also accepts `borderRadius`.

### Custom painters

Draw inside the supplied bounds. Use the supplied paints to retain gradients
and light cell colors. This example rounds opposite corners on each module
and scales the eye radius with the cell size.

```dart
class Leaf extends QrDataModulePainter {
  const Leaf();

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    final r = Radius.circular(module.bounds.shortestSide * 0.44);
    canvas.drawRRect(
      RRect.fromRectAndCorners(module.bounds, topLeft: r, bottomRight: r),
      module.paint,
    );
  }
}

class SoftEye extends QrEyePainter {
  const SoftEye();

  @override
  void paint(Canvas canvas, QrEyeGeometry eye) {
    QrEyePainter.square(borderRadius: eye.moduleSize).paint(canvas, eye);
  }
}

Widget customCode() => QrImageView(
  data: 'https://flutter.dev',
  size: 290,
  padding: const EdgeInsets.all(40),
  backgroundColor: const Color(0xffffffff),
  eyeStyle: const QrEyeStyle(painter: SoftEye()),
  dataModuleStyle: const QrDataModuleStyle(painter: Leaf()),
);
```

For a fully custom eye, keep a closed dark frame, a light gap and a dark
center using `eye.framePaint`, `eye.gapPaint` and `eye.dotPaint`. Use
`module.isDarkAt(rowOffset, columnOffset)` to check neighbors. The module
painter receives light cells when `emptyColor` is visible or you override
`paintsLightModules` to return `true`. Check `module.isDark` to tell them apart.

## Add a logo or widget

Copy [the example compass](example/assets/compass.png) to `assets/compass.png`
and list it under `flutter.assets` in your app's `pubspec.yaml`, or use your
own asset.

```dart
QrImageView logoCode() => QrImageView(
  data: 'https://flutter.dev',
  size: 287,
  padding: const EdgeInsets.all(42),
  backgroundColor: const Color(0xffffffff),
  errorCorrectionLevel: QrErrorCorrectLevel.H,
  embeddedImage: const AssetImage('assets/compass.png'),
  embeddedImageStyle: const QrEmbeddedImageStyle(
    size: Size.square(34),
    safeArea: true,
    safeAreaPadding: EdgeInsets.all(3),
    clipShape: EmbeddedImageShape.circle,
  ),
);
```

`safeArea` skips modules that intersect the cutout. `safeAreaMultiplier`
scales the reserved size before `safeAreaPadding` adds space (accepts any
`EdgeInsetsGeometry`, including `EdgeInsetsDirectional`). `clipShape` crops
the content; setting `clipShape: EmbeddedImageShape.circle` with `safeArea`
also makes the cutout circular, whereas `embeddedImageShape` alone keeps a
rectangular cutout. Use `EmbeddedImageShape.square` with `borderRadius` for
rounded corners. To draw a backing shape, set `embeddedImageShape` and
`shapeColor`.

Use `embeddedWidget` instead of `embeddedImage` for a live overlay:

```dart
Widget badgeCode() => QrImageView(
  data: 'https://flutter.dev',
  size: 287,
  padding: const EdgeInsets.all(42),
  backgroundColor: const Color(0xffffffff),
  errorCorrectionLevel: QrErrorCorrectLevel.H,
  embeddedWidget: const ExcludeSemantics(
    child: FittedBox(
      child: Text('Q', style: TextStyle(color: Color(0xff142d48))),
    ),
  ),
  embeddedImageStyle: const QrEmbeddedImageStyle(
    size: Size.square(34),
    safeArea: true,
    safeAreaPadding: EdgeInsets.all(3),
  ),
);
```

Off-screen export preserves the cutout and omits the live widget. Use an
image for a portable logo, or capture a painted `RepaintBoundary` around
the view to include the widget.

## Encode bytes

```dart
Widget binaryCode(Uint8List bytes) {
  final result = QrValidator.validateBytes(data: bytes);
  if (!result.isValid) {
    return const Text('Choose a smaller payload.');
  }
  return QrImageView.fromBytes(
    data: bytes,
    size: 290,
    padding: const EdgeInsets.all(40),
    backgroundColor: const Color(0xffffffff),
    semanticsLabel: 'QR code containing binary data',
  );
}
```

`fromBytes` preserves the input bytes. Use a reader that supports binary
payloads. For a prebuilt code, pass `result.qrCode!` to
`QrImageView.withQr(qr: ...)` or `QrPainter.withQr(qr: ...)` after validation.
For text, use `QrValidator.validate(data: text)`.

## Export a PNG

Use `await view.toPngBytes(pixelRatio: 2)` to export the configuration of an
existing `QrImageView`. Supply `size:` if the view gets its size from layout.
To generate an image without a widget, use `QrExporter`:

```dart
Future<Uint8List?> exportCode() => QrExporter.toPngBytes(
  data: 'https://flutter.dev',
  size: 290,
  pixelRatio: 2,
  padding: const EdgeInsets.all(40),
  backgroundColor: const Color(0xffffffff),
);
```

This produces a 580 × 580 PNG. Supply either `data` or `qr` to the exporter.
For a logo, pass either `embeddedImageProvider` or a decoded `embeddedImage`.
Invalid arguments (`size <= 0`, `pixelRatio <= 0`, padding leaving no
paintable area, or missing/conflicting inputs) throw `ArgumentError`,
unsupported versions throw `QrUnsupportedVersionException`, oversized
payloads throw `InputTooLongException`, and image-loading errors propagate.
`toImageData` and `toPngBytes` return `null` only when `ui.Image.toByteData`
fails to encode; check for `null` before using the bytes.

For a canvas, pass a `QrPainter` to `CustomPaint`. You can also export the
same painter directly:

```dart
Future<Uint8List?> paintCode() {
  final painter = QrPainter(
    data: 'https://flutter.dev',
    version: QrVersions.auto,
    gapless: true,
    padding: 40,
    backgroundColor: const Color(0xffffffff),
  );
  return painter.toPngBytes(290);
}
```

`QrPainter.padding` is a uniform `double`. Export methods accept additional
`EdgeInsetsGeometry` padding, so the two margins add up. Pass
`textDirection` when exporting with directional insets (default: LTR).
The view, painter and exporter also offer `toImageData` and `toImage`.
Dispose the returned `ui.Image` when finished.

## Performance

Building the QR matrix is 4.5 to 6.4 times faster than in `qr_flutter`.
Painting takes about the same time: between 3 % less and 2 % more, which is
within the noise of the measurement.

| Measurement (median, µs) | qr_flutter | qrcraft | Speedup |
| --- | ---: | ---: | ---: |
| Build the matrix, 1000 characters | 6954 | 1511 | 4.6× |
| Build the matrix, 300 characters | 2058 | 322 | 6.4× |
| Build the matrix, 30 characters | 222 | 49 | 4.5× |
| Paint squares, 1000 characters | 858 | 829 | 1.03× |
| Paint squares, 300 characters | 274 | 266 | 1.03× |
| Paint squares, 30 characters | 41 | 42 | 0.98× |
| Paint circles, 1000 characters | 1179 | 1151 | 1.02× |
| Paint circles, 300 characters | 374 | 371 | 1.01× |
| Paint circles, 30 characters | 52 | 53 | 0.98× |

Each value is the median of three rounds. `qr_flutter` is the original
repository at version 4.1.0 (commit `d5e7206`), measured with the same code.
Measured on an Apple M6 (macOS, arm64) with Flutter 3.50.1. The benchmark runs
inside `flutter test`, so Dart runs in JIT mode with assertions on: absolute
times are higher than in a release build, and they depend on the machine.
Compare the two columns, not the absolute numbers.

To reproduce it from a full clone of this repository:

```sh
tool/benchmark.sh 3
```

## QrImageView reference

| Parameter | Type | Default or behavior |
| --- | --- | --- |
| `data` | `String` or `Uint8List` | Required for the default constructor or `.fromBytes`, respectively. |
| `qr` | `QrCode` | Required for `.withQr`. The code defines its version and correction level. |
| `size` | `double?` | Shortest available side. Provide a size if both axes are unbounded. |
| `padding` | `EdgeInsetsGeometry` | `EdgeInsets.all(10)`. Supports `EdgeInsetsDirectional`. |
| `version` | `int` | `QrVersions.auto` or a fixed version from 1 to 40. |
| `errorCorrectionLevel` | `int` | `QrErrorCorrectLevel.L`. Also accepts `M`, `Q` and `H`. |
| `backgroundColor` | `Color` | Transparent, including the margin. |
| `emptyColor` | `Color?` | `null` leaves light cells and eye gaps transparent. |
| `gradient` | `Gradient?` | `null`. Applies to dark cells and eyes. |
| `eyeStyle` | `QrEyeStyle` | Square black eyes. Supports `painter`, `gradient` and `eyeballStyle`. |
| `dataModuleStyle` | `QrDataModuleStyle` | Square black cells. Supports `painter` and `gradient`. |
| `foregroundColor` | `Color` | Black. Deprecated. Use the two style colors. |
| `gapless` | `bool` | `true` on the view and exporter, `false` on `QrPainter`. |
| `embeddedImage` | `ImageProvider?` | `null`. Center image, mutually exclusive with `embeddedWidget`. |
| `embeddedWidget` | `Widget?` | `null`. Defaults to a quarter of the inner side when present. |
| `embeddedImageStyle` | `QrEmbeddedImageStyle` | Cutout off, multiplier 1, zero `safeAreaPadding`, no `clipShape` or backing shape. |
| `embeddedImageEmitsError` | `bool` | `false` falls back to the code alone if image loading fails. |
| `errorStateBuilder` | `QrErrorBuilder?` | `null` shows an empty area on validation failure. |
| `constrainErrorBounds` | `bool` | `true` constrains the error view to the QR bounds. |
| `semanticsLabel` | `String` | `'qr code'`. Describe the destination or purpose. |
| `key` | `Key?` | `null`. Standard Flutter widget key. |

### QrEmbeddedImageStyle

| Parameter | Type | Default or behavior |
| --- | --- | --- |
| `size` | `Size?` | `null`. Set both dimensions to control the overlay size. |
| `color` | `Color?` | `null`. Optional image tint. |
| `safeArea` | `bool` | `false`. Enable to reserve space behind the overlay. |
| `safeAreaMultiplier` | `double` | `1`. Scales the cutout independently of the overlay. |
| `safeAreaPadding` | `EdgeInsetsGeometry` | `EdgeInsets.zero`. Extra margin around the scaled cutout; supports `EdgeInsetsDirectional`. |
| `clipShape` | `EmbeddedImageShape` | `none`. Use `square` or `circle` to clip the content; `circle` also makes the `safeArea` cutout circular. |
| `embeddedImageShape` | `EmbeddedImageShape` | `none`. Backing shape behind the content (keeps a rectangular `safeArea` unless `clipShape` is `circle`). |
| `shapeColor` | `Color?` | `null`. Override the backing shape's fill. |
| `borderRadius` | `double` | `0`. Applies to square clips and backing shapes. |
