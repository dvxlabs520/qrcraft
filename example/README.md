# qrcraft gallery

Edit the text or URL and switch between six styles. **Preview PNG** renders
a PNG in memory at three times the display size. The preview does not save a
file. The **Widget** sample disables the button because off-screen export
omits live widgets.

- [Sample configurations](lib/samples.dart) include a custom painter, a
  circular image with a cutout and a byte payload.
- [Gallery screen](lib/main_screen.dart) shows how to preview a PNG, label
  the QR for screen readers and keep the original text accessible.

From this directory, check the example with:

```sh
flutter analyze
flutter test
```

To regenerate the [README images](../doc/gallery), run the following commands
in order. The first draws the compass asset. The second exports three QR
codes, checks the white margins and decodes each PNG at full size and at
the README preview width before writing it.

```sh
flutter test tool/compass_test.dart
flutter test tool/gallery_test.dart
```
