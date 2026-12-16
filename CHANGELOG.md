# 1.0.0
- First release of qrcraft.
- Based on `qr_flutter` 4.1.0. For most code moving from `qr_flutter` means changing the import, from `package:qr_flutter/qr_flutter.dart` to `package:qrcraft/qrcraft.dart`, but a few things in the API and in the pictures changed. Read «Breaking and behaviour changes» below.
- Use `qr` `^4.0.1` (from `^3.0.1`). The public API of `qr_flutter` 4.1.0 is kept: `QrCode`, `QrImage`, `QrErrorCorrectLevel` (as numbers) and `InputTooLongException` keep their shape, and the codes are the same (checked against an independent encoder for every version and level).
- Require Dart `^3.13.0` and Flutter `>=3.47.0`, which `qr` 4.0.1 needs.
- The library no longer imports `package:flutter/material.dart`, which is deprecated.
- Fix the code being painted bigger than its container, cutting the edges and the eyes (#104, #182, #194). The size of a module is not rounded to half a pixel any more. Codes whose module size was not a multiple of half a pixel look slightly different (a better fit).
- Fix `errorStateBuilder` not being shown when the data does not fit, also for `QrImageView.withQr` (#213, #229).
- Fix the null check error in `QrPainter` (#223): the code is never `null` now.
- Draw the eye frames as filled shapes (#182, #194). This may also fix the eyes that were not drawn in some cases (#179, #227); we could not reproduce those reports.
- Add `QrPainter.padding` (based on PR #228) and `QrPainter.backgroundColor` (#172).
- `QrPainter` repaints when `color`, `emptyColor` or `gradient` change, and the style classes compare all their fields.
- Remove the debug print "loaded image" (PR #220).
- Add `QrEyePainter` and `QrDataModulePainter` to draw the eyes and the data modules with any shape (#224), with `QrEyeStyle.painter` and `QrDataModuleStyle.painter`. Ready to use shapes, with configurable rounded corners (#192): `QrEyePainter.square(borderRadius:)`, `QrEyePainter.circle()`, `QrDataModulePainter.square()`, `QrDataModulePainter.circle()` and `QrDataModulePainter.rounded(borderRadius:, joined:)`.
- Add `QrImageView.fromBytes` and `QrValidator.validateBytes` to make codes from binary data (#206).
- `QrImageView.padding` accepts any `EdgeInsetsGeometry` (#230, based on PR #231).
- `emptyColor` works: `QrImageView.emptyColor` and `QrPainter.emptyColor` paint the light modules and the ring of the eyes (#210). The ring is now painted inside the frame for the round eyes too; before it was painted over it.
- Add a clean area behind an embedded logo: `QrEmbeddedImageStyle.safeAreaPadding` (#190, #232, based on PR #173), and `QrEmbeddedImageStyle.clipShape` to show the logo in a circle or with rounded corners (#216).
- Add `QrImageView.embeddedWidget` and `QrPainter.embeddedExclusionSize` to put any widget in the middle of the code (#167).
- Add gradients that work with shaders: `QrDataModuleStyle.gradient` and `QrEyeStyle.gradient`; the gradient of the whole code (`gradient`) no longer paints over the background (#143).
- Add `QrEyeStyle.eyeballStyle` (`QrEyeballStyle`): own color, gradient, shape and corner radius for the dot of the eyes (PR #133, PR #188).
- Add `toImage`, `toImageData` and `toPngBytes` to `QrImageView` and `QrPainter`, and `QrExporter` to export a code without a widget (#225, #189, #170).
- The export methods throw an `ArgumentError` for a size, pixel ratio or padding that cannot be used, `InputTooLongException` when the data does not fit, and pass on the errors of the embedded image. `toImageData` and `toPngBytes` return `null` only when the picture cannot be turned into bytes.
- The shapes of `QrEyePainter` and `QrDataModulePainter` work with all of the above: gradients (`QrDataModuleGeometry.paint`, `QrEyeGeometry.framePaint` and `dotPaint`), the eyeball style, `emptyColor` and the clean area behind a logo.
- New tests: the pictures are compared with the ones of `qr_flutter` 4.1.0 pixel by pixel, the codes are compared with the encoder of `zxing2`, and the pictures are read by a decoder.

## Breaking and behaviour changes

Compared with `qr_flutter` 4.1.0:

- `QrBitBuffer` is no longer exported.
- `InputTooLongException` is thrown at another moment and counts other units:
  - `QrCode.fromData` and `QrCode.fromUint8List` throw it when the code is made, not when the picture is made. `QrPainter.withQr` throws it when it is made, if the `QrCode` has more data than fits. `QrImageView` does not throw: it shows `errorStateBuilder`.
  - `providedInput` and `inputLimit` are bits of data without the headers of the code (200 characters in version 1 with level L give `1600 > 136`; `qr_flutter` 4.1.0 gave `1612 > 152`). Do not compare the text of the exception.
- `QrValidator.validate` and `QrValidator.validateBytes` now return `QrValidationStatus.contentTooLong` with an `InputTooLongException` when the data does not fit. `qr_flutter` 4.1.0 answered `valid` for a code that could not be painted. A version that does not exist throws a `RangeError`.
- `QrImageView.padding` and `QrEmbeddedImageStyle.safeAreaPadding` are `EdgeInsetsGeometry`. Any `EdgeInsets` still works. To read a physical side, use `padding.resolve(Directionality.of(context)).left`.
- `QrCode.dataCache` and `QrImage.qrModules` are gone. Use `moduleCount` and `isDark(row, column)`.
- The style classes compare all their fields with `==`, so a widget or painter repaints when any of them changes.
- `emptyColor` is painted now: light modules and the ring of the eyes (#210).
- The gradient of the whole code (`gradient`) no longer paints over the background.
- The size of a module is not rounded to half a pixel (#104). If you compare screenshots, the pixels at the edges of the modules can change.
- The code is centred in an area that is not square (for example a custom `QrPainter` or an export with different padding on each side). Before, it was not centred. The logo and the clean area behind it are centred with the code.
- `QrPainter.padding` and the `padding` of `toPicture`, `toImage`, `toImageData` and `toPngBytes` add up when both are used.

# 4.1.0
- Bump `qr` dependency (from `^3.0.0` to `^3.0.1`).

# 4.0.1 
- Bump `qr` dependency (from `^2.0.0` to `^3.0.0`).
- **BREAKING**: Rename `QrImage` to `QrImageView`

# 4.0.0
- Migrate to null safety

# 3.2.0
- Fix issue where finder patterns don't render correctly with the painter
- Small fixes + optimizations

# 3.1.0
- Fix issue with `emptyColor` rendering.
- Fix a bug related to placeholder image loading.
- Bump to Flutter 1.7+. Flutter API changes have necessitated a bump. Sorry.

# 3.0.1
- Added an example.

# 3.0.0
- Use `QrVersions.auto` and let the library pick the appropriate version for you.
- Add an image that will be overlaid in the centre of the widget. You can specify the image size but not position.
- `QrImage.onError` has been removed. It was horribly broken so we decided to not deprecate it and just remove it totally.
- `QrImage.errorStateBuilder` introduced to allow you to display an in-line `Widget` when an error (such as data too long) occurs. By default the error state `Widget` will be constrained to the `QRImage` bounds (aka a Square) but you can use the `constrainErrorBounds` property to prevent that.
- A bunch of bug fixes you can look at in the source code.

# 2.1.0
- The `gapless` option is now `true` by default.
- Allow assigning `Key` values to `QrImage` widgets.
- Update `qr.dart` dependency.
- `qr.dart` is now exported so you don't need a second `import`.

# 2.0.0
- Flutter 1.2.1 compatibility

# 2.0.0-dev.1
- Fixes issue caused by breaking change in Flutter (https://github.com/flutter/flutter/issues/26655).

# 1.1.6
- Adds analyzer configuration
- Fixes linting issues
- Migrate to Dart 2.x friendly syntax
- Tidy some initialization logic / code
- Bump copyright

# 1.1.5
- Add image data export functions (see `test/painter_tests.dart` for an example)

# 1.1.4
- Add gapless toggle

# 1.1.3
- Lower min sdk version to cater to some older versions of Flutter

# 1.1.2
- The QrImage widget will now autosize if no size has been defined (thanks @romkor!)
- Requires Dart 2 (as so does Flutter)
- Dart 2 pubspec compatability changes

# 1.1.1
- Fixes and issue where the QR image won't get repainted even though the data has changed

# 1.1.0
- Update to 1.0 release of the dart qr library

# 1.0.0
- Initial release
