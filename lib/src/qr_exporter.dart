/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'errors.dart';
import 'input_too_long_exception.dart';
import 'qr_code.dart';
import 'qr_error_correct_level.dart';
import 'qr_painter.dart';
import 'qr_versions.dart';
import 'types.dart';

/// Utility for exporting styled QR codes to [ui.Image], [ByteData], or PNG
/// [Uint8List] bytes without mounting a widget.
///
/// Supports every visual option available in [QrPainter], including background
/// color, padding, empty module color, gradients, eye and eyeball styles, data
/// module styles, and embedded logos via either a pre-decoded [ui.Image] or an
/// [ImageProvider].
class QrExporter {
  QrExporter._();

  /// Renders a QR code to a [ui.Image] respecting all styling options.
  ///
  /// Provide either [data] or a pre-built [qr] code (not both). For embedded
  /// logos, provide either a pre-decoded [embeddedImage] or an
  /// [embeddedImageProvider] (not both).
  ///
  /// Errors:
  /// - Throws [ArgumentError] if neither or both of [data]/[qr] are provided,
  ///   if both [embeddedImage] and [embeddedImageProvider] are provided, or if
  ///   [size], [pixelRatio], or [padding] is invalid.
  /// - Throws [QrUnsupportedVersionException] if [version] is unsupported when
  ///   encoding [data].
  /// - Throws [InputTooLongException] if [data] or [qr] exceeds the capacity of
  ///   the selected version and [errorCorrectionLevel].
  /// - Propagates any image loading error from [embeddedImageProvider].
  ///
  /// The caller is responsible for calling [ui.Image.dispose] on the returned
  /// image when done.
  static Future<ui.Image> toImage({
    required double size,
    String? data,
    QrCode? qr,
    double pixelRatio = 1.0,
    int version = QrVersions.auto,
    int errorCorrectionLevel = QrErrorCorrectLevel.L,
    Color? backgroundColor,
    Color emptyColor = const Color(0x00ffffff),
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    bool gapless = true,
    ui.Image? embeddedImage,
    ImageProvider? embeddedImageProvider,
    ImageConfiguration? imageConfiguration,
    QrEmbeddedImageStyle embeddedImageStyle = const QrEmbeddedImageStyle(),
    Size? embeddedExclusionSize,
    QrEyeStyle eyeStyle = const QrEyeStyle(),
    QrDataModuleStyle dataModuleStyle = const QrDataModuleStyle(),
    Gradient? gradient,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    Color color = const Color(0xff000000),
  }) async {
    if ((data == null) == (qr == null)) {
      throw ArgumentError('Provide either data or qr, not both.');
    }
    if (embeddedImage != null && embeddedImageProvider != null) {
      throw ArgumentError(
        'Provide either embeddedImage or embeddedImageProvider, not both.',
      );
    }
    if (!size.isFinite || size <= 0) {
      throw ArgumentError.value(
        size,
        'size',
        'must be a positive finite number',
      );
    }
    if (!pixelRatio.isFinite || pixelRatio <= 0) {
      throw ArgumentError.value(
        pixelRatio,
        'pixelRatio',
        'must be a positive finite number',
      );
    }
    final resolvedPadding = padding.resolve(textDirection);
    if (size - resolvedPadding.horizontal <= 0 ||
        size - resolvedPadding.vertical <= 0) {
      throw ArgumentError.value(
        padding,
        'padding',
        'size ($size) must be larger than the horizontal and vertical padding',
      );
    }
    if (qr == null && !QrVersions.isSupportedVersion(version)) {
      throw QrUnsupportedVersionException(version);
    }

    ImageInfo? resolvedInfo;
    if (embeddedImageProvider != null) {
      resolvedInfo = await _resolveImageProvider(
        embeddedImageProvider,
        imageConfiguration ?? ImageConfiguration(devicePixelRatio: pixelRatio),
      );
    }

    try {
      final effectiveImage = embeddedImage ?? resolvedInfo?.image;
      final QrPainter painter;
      if (qr != null) {
        painter = QrPainter.withQr(
          qr: qr,
          // ignore: deprecated_member_use_from_same_package
          color: color,
          emptyColor: emptyColor,
          gapless: gapless,
          embeddedImage: effectiveImage,
          embeddedImageStyle: embeddedImageStyle,
          embeddedExclusionSize: embeddedExclusionSize,
          textDirection: textDirection,
          eyeStyle: eyeStyle,
          dataModuleStyle: dataModuleStyle,
          gradient: gradient,
        );
      } else {
        painter = QrPainter(
          data: data!,
          version: version,
          errorCorrectionLevel: errorCorrectionLevel,
          // ignore: deprecated_member_use_from_same_package
          color: color,
          emptyColor: emptyColor,
          gapless: gapless,
          embeddedImage: effectiveImage,
          embeddedImageStyle: embeddedImageStyle,
          embeddedExclusionSize: embeddedExclusionSize,
          textDirection: textDirection,
          eyeStyle: eyeStyle,
          dataModuleStyle: dataModuleStyle,
          gradient: gradient,
        );
      }

      return await painter.toImage(
        size,
        backgroundColor: backgroundColor,
        padding: padding,
        textDirection: textDirection,
        pixelRatio: pixelRatio,
      );
    } finally {
      resolvedInfo?.dispose();
    }
  }

  /// Renders a QR code to [ByteData] in the requested [format] (defaults to
  /// [ui.ImageByteFormat.png]).
  ///
  /// Propagates the same validation, argument, and image-loading errors as
  /// [toImage]. Returns `null` only if [ui.Image.toByteData] returns `null`.
  static Future<ByteData?> toImageData({
    required double size,
    String? data,
    QrCode? qr,
    ui.ImageByteFormat format = ui.ImageByteFormat.png,
    double pixelRatio = 1.0,
    int version = QrVersions.auto,
    int errorCorrectionLevel = QrErrorCorrectLevel.L,
    Color? backgroundColor,
    Color emptyColor = const Color(0x00ffffff),
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    bool gapless = true,
    ui.Image? embeddedImage,
    ImageProvider? embeddedImageProvider,
    ImageConfiguration? imageConfiguration,
    QrEmbeddedImageStyle embeddedImageStyle = const QrEmbeddedImageStyle(),
    Size? embeddedExclusionSize,
    QrEyeStyle eyeStyle = const QrEyeStyle(),
    QrDataModuleStyle dataModuleStyle = const QrDataModuleStyle(),
    Gradient? gradient,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    Color color = const Color(0xff000000),
  }) async {
    final image = await toImage(
      size: size,
      data: data,
      qr: qr,
      pixelRatio: pixelRatio,
      version: version,
      errorCorrectionLevel: errorCorrectionLevel,
      backgroundColor: backgroundColor,
      emptyColor: emptyColor,
      padding: padding,
      textDirection: textDirection,
      gapless: gapless,
      embeddedImage: embeddedImage,
      embeddedImageProvider: embeddedImageProvider,
      imageConfiguration: imageConfiguration,
      embeddedImageStyle: embeddedImageStyle,
      embeddedExclusionSize: embeddedExclusionSize,
      eyeStyle: eyeStyle,
      dataModuleStyle: dataModuleStyle,
      gradient: gradient,
      // ignore: deprecated_member_use_from_same_package
      color: color,
    );
    try {
      return await image.toByteData(format: format);
    } finally {
      image.dispose();
    }
  }

  /// Renders a QR code directly to PNG bytes ([Uint8List]).
  ///
  /// Propagates the same validation, argument, and image-loading errors as
  /// [toImage]. Returns `null` only if PNG encoding in [ui.Image.toByteData]
  /// returns `null`.
  static Future<Uint8List?> toPngBytes({
    required double size,
    String? data,
    QrCode? qr,
    double pixelRatio = 1.0,
    int version = QrVersions.auto,
    int errorCorrectionLevel = QrErrorCorrectLevel.L,
    Color? backgroundColor,
    Color emptyColor = const Color(0x00ffffff),
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    bool gapless = true,
    ui.Image? embeddedImage,
    ImageProvider? embeddedImageProvider,
    ImageConfiguration? imageConfiguration,
    QrEmbeddedImageStyle embeddedImageStyle = const QrEmbeddedImageStyle(),
    Size? embeddedExclusionSize,
    QrEyeStyle eyeStyle = const QrEyeStyle(),
    QrDataModuleStyle dataModuleStyle = const QrDataModuleStyle(),
    Gradient? gradient,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    Color color = const Color(0xff000000),
  }) async {
    final dataBytes = await toImageData(
      size: size,
      data: data,
      qr: qr,
      format: ui.ImageByteFormat.png,
      pixelRatio: pixelRatio,
      version: version,
      errorCorrectionLevel: errorCorrectionLevel,
      backgroundColor: backgroundColor,
      emptyColor: emptyColor,
      padding: padding,
      textDirection: textDirection,
      gapless: gapless,
      embeddedImage: embeddedImage,
      embeddedImageProvider: embeddedImageProvider,
      imageConfiguration: imageConfiguration,
      embeddedImageStyle: embeddedImageStyle,
      embeddedExclusionSize: embeddedExclusionSize,
      eyeStyle: eyeStyle,
      dataModuleStyle: dataModuleStyle,
      gradient: gradient,
      // ignore: deprecated_member_use_from_same_package
      color: color,
    );
    if (dataBytes == null) {
      return null;
    }
    return dataBytes.buffer.asUint8List(
      dataBytes.offsetInBytes,
      dataBytes.lengthInBytes,
    );
  }

  static Future<ImageInfo> _resolveImageProvider(
    ImageProvider provider,
    ImageConfiguration configuration,
  ) {
    final completer = Completer<ImageInfo>();
    final stream = provider.resolve(configuration);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete(info);
        } else {
          info.dispose();
        }
      },
      onError: (err, stackTrace) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.completeError(err, stackTrace);
        }
      },
    );
    stream.addListener(listener);
    return completer.future;
  }
}
