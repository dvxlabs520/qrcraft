# Credits

qrcraft is a continuation of [`qr_flutter`](https://github.com/theyakka/qr.flutter)
4.1.0 by the QR.Flutter authors (see `AUTHORS`), and uses
[`qr`](https://github.com/kevmoo/qr.dart) by Kevin Moore for the QR encoding.

Several fixes and features started as pull requests to `qr_flutter` that were
never merged. Thanks to their authors:

| Pull request | Author | What it is used for |
| --- | --- | --- |
| [#236](https://github.com/theyakka/qr.flutter/pull/236) | @saimskywalker | Moving to `qr` 4.x. |
| [#144](https://github.com/theyakka/qr.flutter/pull/144) | @vanlooverenkoen | Not rounding the module size, which cut the code (#104). |
| [#215](https://github.com/theyakka/qr.flutter/pull/215) | @ilmari-code | The same fix for the module size. |
| [#228](https://github.com/theyakka/qr.flutter/pull/228) | @agrapine | `QrPainter.padding`. |
| [#220](https://github.com/theyakka/qr.flutter/pull/220) | @khemmachattk | Removing the debug print. |
| [#193](https://github.com/theyakka/qr.flutter/pull/193) | @muhammadsaddamnur | The idea of rounded eyes and data modules (#192). |
| [#199](https://github.com/theyakka/qr.flutter/pull/199) | @xaldarof | The idea of an eye border radius (#192). |
| [#231](https://github.com/theyakka/qr.flutter/pull/231) | @andrewse02 | `EdgeInsetsGeometry` for the padding of `QrImageView` (#230). |
| [#173](https://github.com/theyakka/qr.flutter/pull/173) | @SeriousMonk | The clean area behind an embedded logo (#190, #232). |
| [#133](https://github.com/theyakka/qr.flutter/pull/133) | @gibahjoe | The color of the eyeball, apart from the eye (`QrEyeballStyle`). |
| [#188](https://github.com/theyakka/qr.flutter/pull/188) | @imrhk | The style of the eyeball, apart from the eye (`QrEyeballStyle`). |

Where the code is not a copy of the pull request, it is written again for
qrcraft following the same idea.
