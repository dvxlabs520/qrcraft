/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */

/// Thrown when the data does not fit in the requested QR code.
///
/// This keeps the shape of the exception from `package:qr` 3.x. The numbers
/// are measured in bits of data.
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

  /// The amount of data that was provided.
  final int providedInput;

  /// The amount of data that fits.
  final int inputLimit;

  /// A description of the problem.
  final String message;

  @override
  String toString() => 'QrInputTooLongException: $message';
}
