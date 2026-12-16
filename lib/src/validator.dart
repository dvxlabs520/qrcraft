/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 *
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:typed_data';

import 'input_too_long_exception.dart';
import 'qr_code.dart';
import 'qr_error_correct_level.dart';
import 'qr_versions.dart';

/// A utility class for validating and pre-rendering QR code data.
class QrValidator {
  /// Attempt to parse / generate the QR code data and check for any errors. The
  /// resulting [QrValidationResult] object will hold the status of the QR code
  /// as well as the generated QR code data.
  ///
  /// If the data does not fit (in [version] with [errorCorrectionLevel], or in
  /// any version when it is [QrVersions.auto]) the status is
  /// [QrValidationStatus.contentTooLong], [QrValidationResult.error] is an
  /// [InputTooLongException] and there is no code. `qr_flutter` 4.1.0 gave the
  /// status `valid` and a code that could not be painted.
  ///
  /// A [version] that is not [QrVersions.auto] or between 1 and 40 throws a
  /// [RangeError], it is not reported in the result.
  static QrValidationResult validate({
    required String data,
    int version = QrVersions.auto,
    int errorCorrectionLevel = QrErrorCorrectLevel.L,
  }) {
    return _validate(
      fixedVersion: (qrCode) => qrCode.addData(data),
      autoVersion: () => QrCode.fromData(
        data: data,
        errorCorrectLevel: errorCorrectionLevel,
      ),
      version: version,
      errorCorrectionLevel: errorCorrectionLevel,
    );
  }

  /// The same as [validate], for binary [data]. The bytes are stored as they
  /// are, with no text encoding, so any content can be used (upstream issue
  /// #206). The result is the same as [validate]'s when the data does not fit.
  static QrValidationResult validateBytes({
    required Uint8List data,
    int version = QrVersions.auto,
    int errorCorrectionLevel = QrErrorCorrectLevel.L,
  }) {
    return _validate(
      fixedVersion: (qrCode) => qrCode.addByteData(ByteData.sublistView(data)),
      autoVersion: () => QrCode.fromUint8List(
        data: data,
        errorCorrectLevel: errorCorrectionLevel,
      ),
      version: version,
      errorCorrectionLevel: errorCorrectionLevel,
    );
  }

  static QrValidationResult _validate({
    required void Function(QrCode qrCode) fixedVersion,
    required QrCode Function() autoVersion,
    required int version,
    required int errorCorrectionLevel,
  }) {
    try {
      final QrCode qrCode;
      if (version != QrVersions.auto) {
        qrCode = QrCode(version, errorCorrectionLevel);
        fixedVersion(qrCode);
        // Check now that the data fits, instead of failing later while
        // painting (upstream issues #213 and #229).
        buildQr4Code(qrCode);
      } else {
        qrCode = autoVersion();
      }
      return QrValidationResult(
        status: QrValidationStatus.valid,
        qrCode: qrCode,
      );
    } on InputTooLongException catch (title) {
      return QrValidationResult(
        status: QrValidationStatus.contentTooLong,
        error: title,
      );
    } on Exception catch (ex) {
      return QrValidationResult(status: QrValidationStatus.error, error: ex);
    }
  }
}

/// Captures the status or a QR code validation operations, as well as the
/// rendered and validated data / object so that it can be used in any
/// secondary operations (to avoid re-rendering). It also keeps any exception
/// that was thrown.
class QrValidationResult {
  /// Create a new validation result instance.
  QrValidationResult({required this.status, this.qrCode, this.error});

  /// The status of the validation operation.
  QrValidationStatus status;

  /// The rendered QR code data / object.
  QrCode? qrCode;

  /// The exception that was thrown in the event of a non-valid result (if any).
  Exception? error;

  /// The validation result returned a status of valid;
  bool get isValid => status == QrValidationStatus.valid;
}

/// The status of the QR code data you requested to be validated.
enum QrValidationStatus {
  /// The QR code data is valid for the provided parameters.
  valid,

  /// The QR code data is too long for the provided version + error check
  /// configuration or too long to be contained in a QR code. The
  /// [QrValidationResult.error] is an [InputTooLongException].
  contentTooLong,

  /// An unknown / unexpected error occurred when we tried to validate the QR
  /// code data.
  error,
}
