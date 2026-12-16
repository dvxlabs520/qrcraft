/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 *
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

// `package:qr` 4.x is re-exported, except for the types that qrcraft keeps with
// the API of `package:qr` 3.x (and `qr_flutter`): see src/qr_code.dart,
// src/qr_error_correct_level.dart and src/input_too_long_exception.dart.
export 'package:qr/qr.dart'
    hide
        InputTooLongException,
        QrCode,
        QrErrorCorrectLevel,
        QrImage,
        QrValidationResult;


export 'src/errors.dart';
export 'src/input_too_long_exception.dart';
export 'src/qr_exporter.dart';
export 'src/qr_image_view.dart';
export 'src/qr_code.dart' show QrCode, QrImage;
export 'src/qr_error_correct_level.dart' show QrErrorCorrectLevel;
export 'src/qr_painter.dart';
export 'src/qr_versions.dart';
export 'src/shapes.dart';
export 'src/types.dart';
export 'src/validator.dart';
