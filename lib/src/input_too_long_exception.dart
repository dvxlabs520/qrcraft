/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

/// Thrown when the data does not fit in the requested QR code.
///
/// This keeps the shape of the exception from `package:qr` 3.x, but not its
/// numbers. [providedInput] and [inputLimit] are bits of data, counted without
/// the headers of the code (the mode and the length). `package:qr` 3.x counted
/// them with the headers, so for the same data the numbers are smaller here
/// (200 characters in version 1 with level L give `1600 > 136`, and
/// `1612 > 152` in 3.x).
///
/// When it is thrown:
///
/// - `QrCode.fromData` and `QrCode.fromUint8List` throw it when the code is
///   made, if the data does not fit in any version. `package:qr` 3.x threw it
///   later, when the `QrImage` was made.
/// - For a code made with `QrCode(version, level)` and `addData`, it is thrown
///   when the `QrImage`, `QrPainter` or `QrPainter.withQr` is made, as in 3.x.
/// - `QrValidator` does not throw it: it is the `error` of the result.
class InputTooLongException implements Exception {
  /// Creates the exception.
  factory InputTooLongException(int providedInput, int inputLimit) {
    final message = 'Input too long. $providedInput > $inputLimit';
    return InputTooLongException._internal(providedInput, inputLimit, message);
  }

  InputTooLongException._internal(
    this.providedInput,
    this.inputLimit,
    this.message,
  );

  /// The bits of data that were provided.
  final int providedInput;

  /// The most bits of data that fit.
  final int inputLimit;

  /// A description of the problem.
  final String message;

  @override
  String toString() => 'QrInputTooLongException: $message';
}
