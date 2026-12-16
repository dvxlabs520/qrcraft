/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:qr/qr.dart' as qr4;

import 'input_too_long_exception.dart';
import 'qr_error_correct_level.dart';

/// The data of a QR code, with the same API as `QrCode` in `package:qr` 3.x.
///
/// `package:qr` 4.x made its `QrCode` immutable and changed how it is created.
/// This class keeps the mutable 3.x API (`QrCode(version, level)..addData()`,
/// `QrCode.fromData()`, ...) so that code written for `qr_flutter` keeps
/// working. It uses `package:qr` 4.x to do the actual encoding.
class QrCode {
  /// Creates a QR code of a fixed [typeNumber] (version 1 to 40) and
  /// [errorCorrectLevel] (see [QrErrorCorrectLevel]). Add the data with
  /// [addData] or one of the other `add` methods.
  QrCode(this.typeNumber, this.errorCorrectLevel)
    : moduleCount = typeNumber * 4 + 17 {
    RangeError.checkValueInInterval(typeNumber, 1, 40, 'typeNumber');
    toQr4Level(errorCorrectLevel);
  }

  /// Creates a QR code from [data], using the smallest version that fits.
  ///
  /// Throws an [InputTooLongException] if the data does not fit in any version.
  factory QrCode.fromData({
    required String data,
    required int errorCorrectLevel,
  }) {
    final bytes = utf8.encode(data);
    return QrCode._autoSized(
      qr4.QrPayload.fromTypedData(Uint8List.fromList(bytes)),
      errorCorrectLevel,
      bytes.length * 8,
    );
  }

  /// Creates a QR code from binary [data], using the smallest version that
  /// fits.
  ///
  /// Throws an [InputTooLongException] if the data does not fit in any version.
  factory QrCode.fromUint8List({
    required Uint8List data,
    required int errorCorrectLevel,
  }) {
    return QrCode._autoSized(
      qr4.QrPayload.fromTypedData(data),
      errorCorrectLevel,
      data.length * 8,
    );
  }

  factory QrCode._autoSized(
    qr4.QrPayload payload,
    int errorCorrectLevel,
    int rawBits,
  ) {
    final level = toQr4Level(errorCorrectLevel);
    try {
      final sized = qr4.QrCode(payload: payload, errorCorrectLevel: level);
      return QrCode(sized.typeNumber, errorCorrectLevel)
        .._payload = payload
        .._rawBits = rawBits
        .._built = sized;
    } on qr4.InputTooLongException catch (e) {
      throw InputTooLongException(e.inputBits, e.inputLimit);
    }
  }

  /// The QR code version (1 to 40).
  final int typeNumber;

  /// The error correction level. One of the values of [QrErrorCorrectLevel].
  final int errorCorrectLevel;

  /// The number of modules (squares) on each side of the QR code.
  final int moduleCount;

  qr4.QrPayload _payload = qr4.QrPayload();
  int _rawBits = 0;
  qr4.QrCode? _built;
  qr4.QrImage? _rendered;

  /// Adds [data] (encoded as UTF-8, in byte mode).
  void addData(String data) {
    final bytes = utf8.encode(data);
    _add(
      () => _payload.addTypedData(Uint8List.fromList(bytes)),
      bytes.length * 8,
    );
  }

  /// Adds binary [data] (in byte mode).
  void addByteData(ByteData data) {
    _add(() => _payload.addTypedData(data), data.lengthInBytes * 8);
  }

  /// Adds QR Numeric Mode data from a string of digits.
  ///
  /// It is an error if [numberString] contains anything other than the digits
  /// 0 through 9.
  void addNumeric(String numberString) {
    _add(
      () => _payload.addNumeric(numberString),
      ((numberString.length + 2) ~/ 3) * 10,
    );
  }

  /// Adds QR Alphanumeric Mode data.
  void addAlphaNumeric(String alphaNumeric) {
    _add(
      () => _payload.addAlphaNumeric(alphaNumeric),
      ((alphaNumeric.length + 1) ~/ 2) * 11,
    );
  }

  void _add(VoidCallback add, int rawBits) {
    add();
    _rawBits += rawBits;
    _built = null;
    _rendered = null;
  }

  /// Creates (once) the `package:qr` 4.x code for this data.
  ///
  /// Throws an [InputTooLongException] if the data does not fit in
  /// [typeNumber] with [errorCorrectLevel].
  qr4.QrCode _build() {
    final built = _built;
    if (built != null) {
      return built;
    }
    final level = toQr4Level(errorCorrectLevel);
    final result = qr4.QrValidationResult.fromPayload(
      payload: _payload,
      typeNumber: typeNumber,
      errorCorrectLevel: level,
    );
    final code = result.qrCode;
    if (code == null) {
      throw InputTooLongException(_rawBits, _capacityInBits(level));
    }
    return _built = code;
  }

  /// The most data bits (in byte mode, without the headers) that fit in
  /// [typeNumber] with [level].
  int _capacityInBits(qr4.QrErrorCorrectLevel level) {
    var low = 0;
    var high = 4096;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      final fits = qr4.QrValidationResult.fromPayload(
        payload: qr4.QrPayload.fromTypedData(Uint8List(mid)),
        typeNumber: typeNumber,
        errorCorrectLevel: level,
      ).isValid;
      if (fits) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low * 8;
  }
}

/// Returns the `package:qr` 4.x image of [qrCode] with the best mask pattern.
///
/// The image is made once and kept in [qrCode] until more data is added, so a
/// painter and a widget that use the same [QrCode] do not repeat the work of
/// choosing the mask.
///
/// Throws an [InputTooLongException] if the data does not fit.
qr4.QrImage buildQr4Image(QrCode qrCode) =>
    qrCode._rendered ??= qr4.QrImage(qrCode._build());

/// Returns the `package:qr` 4.x code behind [qrCode].
///
/// Throws an [InputTooLongException] if the data does not fit.
qr4.QrCode buildQr4Code(QrCode qrCode) => qrCode._build();

/// Renders the encoded data from a [QrCode] in a portable format, with the same
/// API as `QrImage` in `package:qr` 3.x.
class QrImage {
  /// Generates a [QrImage] with the best mask pattern encoding [qrCode].
  ///
  /// Throws an [InputTooLongException] if the data does not fit in [qrCode].
  QrImage(QrCode qrCode) : _image = buildQr4Image(qrCode);

  /// Generates a specific image for the [qrCode] and [maskPattern].
  ///
  /// Throws an [InputTooLongException] if the data does not fit in [qrCode].
  QrImage.withMaskPattern(QrCode qrCode, int maskPattern)
    : _image = qr4.QrImage.withMaskPattern(buildQr4Code(qrCode), maskPattern);

  final qr4.QrImage _image;

  /// The number of modules (squares) on each side of the QR code.
  int get moduleCount => _image.moduleCount;

  /// The QR code version (1 to 40).
  int get typeNumber => _image.typeNumber;

  /// The error correction level. One of the values of [QrErrorCorrectLevel].
  int get errorCorrectLevel => fromQr4Level(_image.errorCorrectLevel);

  /// The mask pattern (0 to 7) that was applied.
  int get maskPattern => _image.maskPattern;

  /// Whether the module at [row] and [col] is dark.
  bool isDark(int row, int col) => _image.isDark(row, col);
}
