/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 *
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'errors.dart';
import 'qr_code.dart';
import 'qr_error_correct_level.dart';
import 'qr_versions.dart';
import 'shapes.dart';
import 'types.dart';
import 'validator.dart';

// ignore_for_file: deprecated_member_use_from_same_package

const int _finderPatternLimit = 7;

// default colors for the qr code pixels
const Color _qrDefaultColor = Color(0xff000000);
const Color _qrDefaultEmptyColor = Color(0x00ffffff);

/// A [CustomPainter] object that you can use to paint a QR code.
class QrPainter extends CustomPainter {
  /// Create a new QRPainter with passed options (or defaults).
  QrPainter({
    required String data,
    required this.version,
    this.errorCorrectionLevel = QrErrorCorrectLevel.L,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    this.color = _qrDefaultColor,
    this.emptyColor = _qrDefaultEmptyColor,
    this.gapless = false,
    this.embeddedImage,
    this.embeddedImageStyle = const QrEmbeddedImageStyle(),
    this.embeddedExclusionSize,
    this.textDirection = TextDirection.ltr,
    this.eyeStyle = const QrEyeStyle(),
    this.dataModuleStyle = const QrDataModuleStyle(),
    this.gradient,
    this.padding = 0,
    this.backgroundColor,
  })  : assert(
          QrVersions.isSupportedVersion(version),
          'QR code version $version is not supported',
        ),
        assert(padding >= 0, 'The padding cannot be negative'),
        _qr = _validatedQr(data, version, errorCorrectionLevel) {
    _qrImage = QrImage(_qr);
  }

  /// Create a new QrPainter with a pre-validated/created [QrCode] object. This
  /// constructor is useful when you have a custom validation / error handling
  /// flow or for when you need to pre-validate the QR data.
  QrPainter.withQr({
    required QrCode qr,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    this.color = _qrDefaultColor,
    this.emptyColor = _qrDefaultEmptyColor,
    this.gapless = false,
    this.embeddedImage,
    this.embeddedImageStyle = const QrEmbeddedImageStyle(),
    this.embeddedExclusionSize,
    this.textDirection = TextDirection.ltr,
    this.eyeStyle = const QrEyeStyle(),
    this.dataModuleStyle = const QrDataModuleStyle(),
    this.gradient,
    this.padding = 0,
    this.backgroundColor,
  })  : assert(padding >= 0, 'The padding cannot be negative'),
        _qr = qr,
        version = qr.typeNumber,
        errorCorrectionLevel = qr.errorCorrectLevel {
    // Made here, not when the code is first painted, so that a code with more
    // data than fits throws an InputTooLongException from the constructor.
    _qrImage = QrImage(_qr);
  }

  /// The QR code version.
  final int version; // the qr code version

  /// The error correction level of the QR code.
  final int errorCorrectionLevel; // the qr code error correction level

  /// The color of the squares.
  @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
  final Color color;

  /// Optional global gradient applied to both data modules and finder pattern
  /// eyes unless overridden by [dataModuleStyle] or [eyeStyle].
  final Gradient? gradient;

  /// The color used to paint empty (light) modules and the inner ring of
  /// finder patterns.
  ///
  /// Defaults to transparent (`Color(0x00ffffff)`), in which case empty
  /// modules are skipped and only dark modules are painted.
  final Color emptyColor;

  /// If set to false, the painter will leave a 1px gap between each of the
  /// squares.
  final bool gapless;

  /// The image data to embed (as an overlay) in the QR code. The image will
  /// be added to the center of the QR code.
  final ui.Image? embeddedImage;

  /// Styling options for the image overlay.
  final QrEmbeddedImageStyle embeddedImageStyle;

  /// Optional size of a centered exclusion zone (for example, an embedded
  /// widget overlay) used to compute [embeddedImageStyle]'s safe area cutout
  /// and background shape when [embeddedImage] is `null`.
  final Size? embeddedExclusionSize;

  /// The [TextDirection] used to resolve directional padding such as
  /// [QrEmbeddedImageStyle.safeAreaPadding]. Defaults to [TextDirection.ltr].
  final TextDirection textDirection;

  /// Styling option for QR Eye ball and frame.
  final QrEyeStyle eyeStyle;

  /// Styling option for QR data module.
  final QrDataModuleStyle dataModuleStyle;

  /// The margin, in logical pixels, that is left empty around the code on every
  /// side. The code is made smaller to leave this room, so the painter never
  /// paints outside of the area it is given.
  ///
  /// This is not the `padding` of [toPicture], [toImage], [toImageData] and
  /// [toPngBytes]: those leave a margin around the area the painter paints in,
  /// so when both are used the two margins add up.
  final double padding;

  /// The color that fills the whole area of the painter (including the
  /// [padding]) before the code is painted. When it is `null` (the default)
  /// nothing is painted behind the code and the area stays transparent.
  ///
  /// This is the way to give a background to a code that is not shown inside a
  /// widget, for example the one made by [toImage] or [toImageData], or by
  /// [QrPainter.withQr].
  final Color? backgroundColor;

  /// The base QR code data. It is set when the painter is created, so it is
  /// never `null`.
  final QrCode _qr;

  /// QR Image renderer
  late final QrImage _qrImage;

  /// This is the version (after calculating) that we will use if the user has
  /// requested the 'auto' version.
  int get _calcVersion => _qr.typeNumber;

  /// The size of the 'gap' between the pixels
  final double _gapSize = 0.25;

  /// The paint of the dark data modules.
  final Paint _pixelPaint = Paint()..style = PaintingStyle.fill;

  /// The paint of the light data modules.
  final Paint _emptyPixelPaint = Paint()..style = PaintingStyle.fill;

  /// Reusable paints for finder pattern geometry and custom module painters.
  final Paint _eyeFramePaint = Paint()..style = PaintingStyle.fill;
  final Paint _eyeDotPaint = Paint()..style = PaintingStyle.fill;
  final Paint _eyeGapPaint = Paint()..style = PaintingStyle.fill;
  final Paint _customDarkModulePaint = Paint()..style = PaintingStyle.fill;
  final Paint _customLightModulePaint = Paint()..style = PaintingStyle.fill;

  TextDirection? _exportTextDirection;

  static QrCode _validatedQr(String data, int version, int level) {
    if (!QrVersions.isSupportedVersion(version)) {
      throw QrUnsupportedVersionException(version);
    }
    // configure and make the QR code data
    final validationResult = QrValidator.validate(
      data: data,
      version: version,
      errorCorrectionLevel: level,
    );
    final qrCode = validationResult.qrCode;
    if (!validationResult.isValid || qrCode == null) {
      throw validationResult.error ??
          StateError('The QR code could not be created');
    }
    return qrCode;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // if the widget has a zero size side then we cannot continue painting.
    if (size.shortestSide == 0) {
      debugPrint(
          "[QR] WARN: width or height is zero. You should set a 'size' value "
          'or nest this painter in a Widget that defines a non-zero size');
      return;
    }

    if (backgroundColor != null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor!);
    }
    if (padding > 0) {
      final innerSize = Size(
        math.max(0, size.width - 2 * padding),
        math.max(0, size.height - 2 * padding),
      );
      if (innerSize.shortestSide == 0) {
        return;
      }
      canvas.save();
      canvas.translate(padding, padding);
      _paintCode(canvas, innerSize);
      canvas.restore();
    } else {
      _paintCode(canvas, size);
    }
  }

  /// Paints the code in the middle of [size]. The code is a square as long as
  /// the shortest side, so in an area that is not square it is centered, and
  /// the logo and its clean area are placed over the code, not over the whole
  /// area.
  void _paintCode(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final dx = (size.width - side) / 2;
    final dy = (size.height - side) / 2;
    if (dx == 0 && dy == 0) {
      _paintSquareCode(canvas, size);
      return;
    }
    canvas.save();
    canvas.translate(dx, dy);
    _paintSquareCode(canvas, Size.square(side));
    canvas.restore();
  }

  void _paintSquareCode(Canvas canvas, Size size) {
    final paintMetrics = _PaintMetrics(
      containerSize: size.shortestSide,
      moduleCount: _qr.moduleCount,
      gapSize: gapless ? 0 : _gapSize,
    );

    // draw the finder pattern elements
    _drawFinderPatternItem(
      FinderPatternPosition.topLeft,
      canvas,
      paintMetrics,
    );
    _drawFinderPatternItem(
      FinderPatternPosition.bottomLeft,
      canvas,
      paintMetrics,
    );
    _drawFinderPatternItem(
      FinderPatternPosition.topRight,
      canvas,
      paintMetrics,
    );

    // DEBUG: draw the inner content boundary
//    final paint = Paint()..style = ui.PaintingStyle.stroke;
//    paint.strokeWidth = 1;
//    paint.color = const Color(0x55222222);
//    canvas.drawRect(
//        Rect.fromLTWH(paintMetrics.inset, paintMetrics.inset,
//            paintMetrics.innerContentSize, paintMetrics.innerContentSize),
//        paint);

    Size? overlaySize;
    Offset? overlayPosition;
    Rect? safeAreaRect;
    final useCircularSafeArea = _useCircularSafeArea;
    if (embeddedImage != null) {
      final originalSize = Size(
        embeddedImage!.width.toDouble(),
        embeddedImage!.height.toDouble(),
      );
      final requestedSize = embeddedImageStyle.size;
      overlaySize = _scaledAspectSize(size, originalSize, requestedSize);
    } else if (embeddedExclusionSize != null) {
      if (!embeddedExclusionSize!.isEmpty) {
        overlaySize = embeddedExclusionSize;
      } else if (_hasOneNonZeroSide(embeddedExclusionSize!)) {
        overlaySize = Size.square(embeddedExclusionSize!.longestSide);
      } else {
        overlaySize = Size.square(0.25 * size.shortestSide);
      }
    }

    if (overlaySize != null) {
      overlayPosition = Offset(
        (size.width - overlaySize.width) / 2.0,
        (size.height - overlaySize.height) / 2.0,
      );
      if (embeddedImageStyle.safeArea) {
        safeAreaRect = _computeSafeAreaRect(
          size,
          overlaySize,
          embeddedImageStyle,
        );
      }

      if (embeddedImageStyle.embeddedImageShape != EmbeddedImageShape.none) {
        final shapeColor = embeddedImageStyle.shapeColor ?? color;

        final squareRect = Rect.fromLTWH(
          overlayPosition.dx,
          overlayPosition.dy,
          overlaySize.width,
          overlaySize.height,
        );

        final paint = Paint()..color = shapeColor;

        switch (embeddedImageStyle.embeddedImageShape) {
          case EmbeddedImageShape.square:
            if (embeddedImageStyle.borderRadius > 0) {
              final roundedRect = RRect.fromRectAndRadius(
                squareRect,
                Radius.circular(embeddedImageStyle.borderRadius),
              );
              canvas.drawRRect(roundedRect, paint);
            } else {
              canvas.drawRect(squareRect, paint);
            }
            break;
          case EmbeddedImageShape.circle:
            final roundedRect = RRect.fromRectAndRadius(
              squareRect,
              Radius.circular(squareRect.width / 2),
            );
            canvas.drawRRect(roundedRect, paint);
            break;
          case EmbeddedImageShape.none:
            break;
        }
      }
    }

    final isGapless = gapless;
    final gap = isGapless ? 0.0 : _gapSize;
    // get the painters for the pixel information
    final pixelPaint = _pixelPaint;
    final moduleGradient = dataModuleStyle.gradient ?? gradient;
    ui.Shader? moduleShader;
    if (moduleGradient != null) {
      final qrBounds = Rect.fromLTWH(
        paintMetrics.inset,
        paintMetrics.inset,
        paintMetrics.innerContentSize,
        paintMetrics.innerContentSize,
      );
      moduleShader = moduleGradient.createShader(qrBounds);
      pixelPaint
        ..shader = moduleShader
        ..color = _qrDefaultColor;
    } else {
      pixelPaint.color = dataModuleStyle.color ?? color;
    }

    final emptyPixelPaint = _emptyPixelPaint..color = emptyColor;
    final hasEmptyColor = emptyColor.a > 0;
    final customPainter = dataModuleStyle.painter;
    final hasSafeArea = safeAreaRect != null && !safeAreaRect.isEmpty;
    final dataModuleShape = dataModuleStyle.dataModuleShape;
    final borderRadiusValue = dataModuleStyle.borderRadius;
    final isRoundedOutsideCorners = dataModuleStyle.roundedOutsideCorners;
    final moduleCount = _qr.moduleCount;
    final qrImage = _qrImage;
    final inset = paintMetrics.inset;
    final pixelSize = paintMetrics.pixelSize;
    final step = pixelSize + gap;
    final finderFarStart = moduleCount - _finderPatternLimit;

    // Fast path for the common case: built-in square or circle modules with
    // no safeArea cutout, no emptyColor, no rounded corners, and no custom
    // module painter.
    if (customPainter == null &&
        !hasEmptyColor &&
        !isRoundedOutsideCorners &&
        !hasSafeArea &&
        borderRadiusValue == 0) {
      if (dataModuleShape == QrDataModuleShape.square) {
        if (!isGapless) {
          for (var x = 0; x < moduleCount; x++) {
            final left = inset + x * step;
            final xInLeft = x < _finderPatternLimit;
            final xInRight = x >= finderFarStart;
            for (var y = 0; y < moduleCount; y++) {
              if ((y < _finderPatternLimit && (xInLeft || xInRight)) ||
                  (y >= finderFarStart && xInLeft)) {
                continue;
              }
              if (!qrImage.isDark(y, x)) {
                continue;
              }
              canvas.drawRect(
                Rect.fromLTWH(left, inset + y * step, pixelSize, pixelSize),
                pixelPaint,
              );
            }
          }
        } else {
          for (var x = 0; x < moduleCount; x++) {
            final left = inset + x * step;
            final xInLeft = x < _finderPatternLimit;
            final xInRight = x >= finderFarStart;
            final hasNextX = x + 1 < moduleCount;
            for (var y = 0; y < moduleCount; y++) {
              if ((y < _finderPatternLimit && (xInLeft || xInRight)) ||
                  (y >= finderFarStart && xInLeft)) {
                continue;
              }
              if (!qrImage.isDark(y, x)) {
                continue;
              }
              final w = hasNextX && qrImage.isDark(y, x + 1)
                  ? pixelSize + 0.5
                  : pixelSize;
              final h = y + 1 < moduleCount && qrImage.isDark(y + 1, x)
                  ? pixelSize + 0.5
                  : pixelSize;
              canvas.drawRect(
                Rect.fromLTWH(left, inset + y * step, w, h),
                pixelPaint,
              );
            }
          }
        }
      } else {
        if (!isGapless) {
          final circleRadius = Radius.circular(pixelSize / 2);
          for (var x = 0; x < moduleCount; x++) {
            final left = inset + x * step;
            final xInLeft = x < _finderPatternLimit;
            final xInRight = x >= finderFarStart;
            for (var y = 0; y < moduleCount; y++) {
              if ((y < _finderPatternLimit && (xInLeft || xInRight)) ||
                  (y >= finderFarStart && xInLeft)) {
                continue;
              }
              if (!qrImage.isDark(y, x)) {
                continue;
              }
              final top = inset + y * step;
              canvas.drawRRect(
                RRect.fromLTRBR(
                  left,
                  top,
                  left + pixelSize,
                  top + pixelSize,
                  circleRadius,
                ),
                pixelPaint,
              );
            }
          }
        } else {
          final baseRadius = Radius.circular(pixelSize / 2);
          final wideRadius = Radius.circular((pixelSize + 0.5) / 2);
          for (var x = 0; x < moduleCount; x++) {
            final left = inset + x * step;
            final xInLeft = x < _finderPatternLimit;
            final xInRight = x >= finderFarStart;
            final hasNextX = x + 1 < moduleCount;
            for (var y = 0; y < moduleCount; y++) {
              if ((y < _finderPatternLimit && (xInLeft || xInRight)) ||
                  (y >= finderFarStart && xInLeft)) {
                continue;
              }
              if (!qrImage.isDark(y, x)) {
                continue;
              }
              final wide = hasNextX && qrImage.isDark(y, x + 1);
              final w = wide ? pixelSize + 0.5 : pixelSize;
              final h = y + 1 < moduleCount && qrImage.isDark(y + 1, x)
                  ? pixelSize + 0.5
                  : pixelSize;
              final top = inset + y * step;
              canvas.drawRRect(
                RRect.fromLTRBR(
                  left,
                  top,
                  left + w,
                  top + h,
                  wide ? wideRadius : baseRadius,
                ),
                pixelPaint,
              );
            }
          }
        }
      }
    } else {
      final borderRadius = Radius.circular(borderRadiusValue);
      final outsideBorderRadius =
          Radius.circular(dataModuleStyle.outsideBorderRadius);
      final paintsLight =
          customPainter != null && customPainter.paintsLightModules;
      bool isDarkAtCallback(int row, int column) => _isDarkOnSide(
            column,
            row,
            safeAreaRect,
            paintMetrics,
            gap,
          );

      for (var x = 0; x < moduleCount; x++) {
        final xInLeft = x < _finderPatternLimit;
        final xInRight = x >= finderFarStart;
        for (var y = 0; y < moduleCount; y++) {
          // draw the finder patterns independently
          if ((y < _finderPatternLimit && (xInLeft || xInRight)) ||
              (y >= finderFarStart && xInLeft)) {
            continue;
          }
          final isDark = qrImage.isDark(y, x);
          if (customPainter == null) {
            if (!isDark && !hasEmptyColor && !isRoundedOutsideCorners) {
              continue;
            }
          } else if (!isDark && !hasEmptyColor && !paintsLight) {
            continue;
          }
          // Check safe area against the un-tweaked module cell so gapless
          // sub-pixel extensions do not asymmetrically clip neighboring
          // modules.
          if (hasSafeArea &&
              _isInSafeArea(
                _createModuleCellRect(paintMetrics, x, y, gap),
                safeAreaRect,
                circular: useCircularSafeArea,
              )) {
            continue;
          }
          if (customPainter != null) {
            final moduleColor = isDark ? pixelPaint.color : emptyColor;
            final shader = isDark ? moduleShader : null;
            final customPaint =
                (isDark ? _customDarkModulePaint : _customLightModulePaint)
                  ..style = PaintingStyle.fill
                  ..strokeWidth = 0
                  ..color = moduleColor;
            if (shader != null) {
              customPaint.shader = shader;
            }
            // The painter gets the same color, gradient and emptyColor as the
            // built in shapes: light modules are only given to it when it asks
            // for them or when the code has a visible emptyColor.
            customPainter.paint(
              canvas,
              QrDataModuleGeometry(
                bounds: isDark
                    ? _createDataModuleRect(
                        paintMetrics,
                        x,
                        y,
                        gap,
                        safeAreaRect: safeAreaRect,
                        circularSafeArea: useCircularSafeArea,
                      )
                    : _createEmptyModuleRect(
                        paintMetrics,
                        x,
                        y,
                        gap,
                        safeAreaRect: safeAreaRect,
                        circularSafeArea: useCircularSafeArea,
                      ),
                row: y,
                column: x,
                moduleCount: moduleCount,
                isDark: isDark,
                color: moduleColor,
                shader: shader,
                isDarkAt: isDarkAtCallback,
                paint: customPaint,
              ),
            );
            continue;
          }
          // paint a pixel
          final squareRect = isDark
              ? _createDataModuleRect(
                  paintMetrics,
                  x,
                  y,
                  gap,
                  safeAreaRect: safeAreaRect,
                  circularSafeArea: useCircularSafeArea,
                )
              : _createEmptyModuleRect(
                  paintMetrics,
                  x,
                  y,
                  gap,
                  safeAreaRect: safeAreaRect,
                  circularSafeArea: useCircularSafeArea,
                );
          if (!isDark) {
            if (hasEmptyColor) {
              switch (dataModuleShape) {
                case QrDataModuleShape.square:
                  canvas.drawRect(squareRect, emptyPixelPaint);
                  break;
                case QrDataModuleShape.circle:
                  final roundedRect = RRect.fromRectAndRadius(
                    squareRect,
                    Radius.circular(squareRect.width / 2),
                  );
                  canvas.drawRRect(roundedRect, emptyPixelPaint);
                  break;
              }
            }
            if (isRoundedOutsideCorners &&
                dataModuleShape == QrDataModuleShape.square &&
                borderRadiusValue > 0) {
              final isDarkLeft = _isDarkOnSide(
                x - 1,
                y,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkTop = _isDarkOnSide(
                x,
                y - 1,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkRight = _isDarkOnSide(
                x + 1,
                y,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkBottom = _isDarkOnSide(
                x,
                y + 1,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkTopLeft = _isDarkOnSide(
                x - 1,
                y - 1,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkTopRight = _isDarkOnSide(
                x + 1,
                y - 1,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkBottomLeft = _isDarkOnSide(
                x - 1,
                y + 1,
                safeAreaRect,
                paintMetrics,
                gap,
              );
              final isDarkBottomRight = _isDarkOnSide(
                x + 1,
                y + 1,
                safeAreaRect,
                paintMetrics,
                gap,
              );

              // The corners are cut out of the rect that a dark module would
              // have, as they always were.
              final cornerRect = _createDataModuleRect(
                paintMetrics,
                x,
                y,
                gap,
                safeAreaRect: safeAreaRect,
                circularSafeArea: useCircularSafeArea,
              );
              final roundedRect = RRect.fromRectAndCorners(
                cornerRect,
                topLeft: isDarkTop && isDarkLeft && isDarkTopLeft
                    ? outsideBorderRadius
                    : Radius.zero,
                topRight: isDarkTop && isDarkRight && isDarkTopRight
                    ? outsideBorderRadius
                    : Radius.zero,
                bottomLeft: isDarkBottom && isDarkLeft && isDarkBottomLeft
                    ? outsideBorderRadius
                    : Radius.zero,
                bottomRight: isDarkBottom && isDarkRight && isDarkBottomRight
                    ? outsideBorderRadius
                    : Radius.zero,
              );
              canvas.drawPath(
                Path.combine(
                  PathOperation.difference,
                  Path()..addRect(cornerRect),
                  Path()
                    ..addRRect(roundedRect)
                    ..close(),
                ),
                pixelPaint,
              );
            }
            continue;
          }
          switch (dataModuleShape) {
            case QrDataModuleShape.square:
              if (borderRadiusValue > 0) {
                // If pixel isDark == true and outside safe area
                // then can't be rounded
                final isDarkLeft = _isDarkOnSide(
                  x - 1,
                  y,
                  safeAreaRect,
                  paintMetrics,
                  gap,
                );
                final isDarkTop = _isDarkOnSide(
                  x,
                  y - 1,
                  safeAreaRect,
                  paintMetrics,
                  gap,
                );
                final isDarkRight = _isDarkOnSide(
                  x + 1,
                  y,
                  safeAreaRect,
                  paintMetrics,
                  gap,
                );
                final isDarkBottom = _isDarkOnSide(
                  x,
                  y + 1,
                  safeAreaRect,
                  paintMetrics,
                  gap,
                );

                final roundedRect = RRect.fromRectAndCorners(
                  squareRect,
                  topLeft:
                      isDarkTop || isDarkLeft ? Radius.zero : borderRadius,
                  topRight:
                      isDarkTop || isDarkRight ? Radius.zero : borderRadius,
                  bottomLeft:
                      isDarkBottom || isDarkLeft ? Radius.zero : borderRadius,
                  bottomRight:
                      isDarkBottom || isDarkRight ? Radius.zero : borderRadius,
                );
                canvas.drawRRect(roundedRect, pixelPaint);
              } else {
                canvas.drawRect(squareRect, pixelPaint);
              }
              break;
            case QrDataModuleShape.circle:
              final roundedRect = RRect.fromRectAndRadius(
                squareRect,
                Radius.circular(squareRect.width / 2),
              );
              canvas.drawRRect(roundedRect, pixelPaint);
              break;
          }
        }
      }
    }

    // draw the image overlay.
    if (embeddedImage != null) {
      _drawImageOverlay(
        canvas,
        overlayPosition!,
        overlaySize!,
        embeddedImageStyle,
      );
    }
  }

  bool _isDarkOnSide(
    int x,
    int y,
    Rect? safeAreaRect,
    _PaintMetrics paintMetrics,
    num gap,
  ) {
    final maxIndexPixel = _qrImage.moduleCount - 1;
    if (x < 0 || x > maxIndexPixel || y < 0 || y > maxIndexPixel) {
      return false;
    }
    if (!_qrImage.isDark(y, x)) {
      return false;
    }
    if (safeAreaRect == null || safeAreaRect.isEmpty) {
      return true;
    }
    return !_isInSafeArea(
      _createModuleCellRect(paintMetrics, x, y, gap),
      safeAreaRect,
      circular: _useCircularSafeArea,
    );
  }

  bool get _useCircularSafeArea =>
      embeddedImageStyle.clipShape == EmbeddedImageShape.circle;

  Rect _computeSafeAreaRect(
    Size canvasSize,
    Size overlaySize,
    QrEmbeddedImageStyle style,
  ) {
    final resolvedPadding = style.safeAreaPadding.resolve(
      _exportTextDirection ?? textDirection,
    );
    final scaledWidth = overlaySize.width * style.safeAreaMultiplier;
    final scaledHeight = overlaySize.height * style.safeAreaMultiplier;
    final left =
        (canvasSize.width - scaledWidth) / 2.0 - resolvedPadding.left;
    final top =
        (canvasSize.height - scaledHeight) / 2.0 - resolvedPadding.top;
    return Rect.fromLTWH(
      left,
      top,
      scaledWidth + resolvedPadding.horizontal,
      scaledHeight + resolvedPadding.vertical,
    );
  }

  bool _isInSafeArea(
    Rect cellRect,
    Rect? safeAreaRect, {
    bool circular = false,
  }) {
    if (safeAreaRect == null || safeAreaRect.isEmpty) {
      return false;
    }
    if (!safeAreaRect.overlaps(cellRect)) {
      return false;
    }
    if (!circular) {
      return true;
    }
    final rx = safeAreaRect.width / 2.0;
    final ry = safeAreaRect.height / 2.0;
    if (rx <= 0 || ry <= 0) {
      return false;
    }
    final center = safeAreaRect.center;
    final closestX = center.dx.clamp(cellRect.left, cellRect.right);
    final closestY = center.dy.clamp(cellRect.top, cellRect.bottom);
    final dx = (closestX - center.dx) / rx;
    final dy = (closestY - center.dy) / ry;
    return (dx * dx + dy * dy) < 1.0;
  }

  Rect _createModuleCellRect(
    _PaintMetrics paintMetrics,
    int x,
    int y,
    num gap,
  ) {
    final left = paintMetrics.inset + (x * (paintMetrics.pixelSize + gap));
    final top = paintMetrics.inset + (y * (paintMetrics.pixelSize + gap));
    return Rect.fromLTWH(
      left,
      top,
      paintMetrics.pixelSize,
      paintMetrics.pixelSize,
    );
  }

  Rect _createDataModuleRect(
    _PaintMetrics paintMetrics,
    int x,
    int y,
    num gap, {
    Rect? safeAreaRect,
    bool circularSafeArea = false,
  }) {
    final left = paintMetrics.inset + (x * (paintMetrics.pixelSize + gap));
    final top = paintMetrics.inset + (y * (paintMetrics.pixelSize + gap));
    var pixelHTweak = 0.0;
    var pixelVTweak = 0.0;
    if (gapless) {
      final hasSafeArea = safeAreaRect != null && !safeAreaRect.isEmpty;
      if (_hasAdjacentHorizontalPixel(x, y, _qr.moduleCount) &&
          (!hasSafeArea ||
              !_isInSafeArea(
                _createModuleCellRect(paintMetrics, x + 1, y, gap),
                safeAreaRect,
                circular: circularSafeArea,
              ))) {
        pixelHTweak = 0.5;
      }
      if (_hasAdjacentVerticalPixel(x, y, _qr.moduleCount) &&
          (!hasSafeArea ||
              !_isInSafeArea(
                _createModuleCellRect(paintMetrics, x, y + 1, gap),
                safeAreaRect,
                circular: circularSafeArea,
              ))) {
        pixelVTweak = 0.5;
      }
    }
    return Rect.fromLTWH(
      left,
      top,
      paintMetrics.pixelSize + pixelHTweak,
      paintMetrics.pixelSize + pixelVTweak,
    );
  }

  Rect _createEmptyModuleRect(
    _PaintMetrics paintMetrics,
    int x,
    int y,
    num gap, {
    Rect? safeAreaRect,
    bool circularSafeArea = false,
  }) {
    final left = paintMetrics.inset + (x * (paintMetrics.pixelSize + gap));
    final top = paintMetrics.inset + (y * (paintMetrics.pixelSize + gap));
    var pixelHTweak = 0.0;
    var pixelVTweak = 0.0;
    if (gapless) {
      final hasSafeArea = safeAreaRect != null && !safeAreaRect.isEmpty;
      if (x + 1 < _qr.moduleCount &&
          !_isFinderPatternPosition(x + 1, y) &&
          !_qrImage.isDark(y, x + 1) &&
          (!hasSafeArea ||
              !_isInSafeArea(
                _createModuleCellRect(paintMetrics, x + 1, y, gap),
                safeAreaRect,
                circular: circularSafeArea,
              ))) {
        pixelHTweak = 0.5;
      }
      if (y + 1 < _qr.moduleCount &&
          !_isFinderPatternPosition(x, y + 1) &&
          !_qrImage.isDark(y + 1, x) &&
          (!hasSafeArea ||
              !_isInSafeArea(
                _createModuleCellRect(paintMetrics, x, y + 1, gap),
                safeAreaRect,
                circular: circularSafeArea,
              ))) {
        pixelVTweak = 0.5;
      }
    }
    return Rect.fromLTWH(
      left,
      top,
      paintMetrics.pixelSize + pixelHTweak,
      paintMetrics.pixelSize + pixelVTweak,
    );
  }

  bool _hasAdjacentVerticalPixel(int x, int y, int moduleCount) {
    if (y + 1 >= moduleCount) {
      return false;
    }
    return _qrImage.isDark(y + 1, x);
  }

  bool _hasAdjacentHorizontalPixel(int x, int y, int moduleCount) {
    if (x + 1 >= moduleCount) {
      return false;
    }
    return _qrImage.isDark(y, x + 1);
  }

  bool _isFinderPatternPosition(int x, int y) {
    final isTopLeft = y < _finderPatternLimit && x < _finderPatternLimit;
    final isBottomLeft = y < _finderPatternLimit &&
        (x >= _qr.moduleCount - _finderPatternLimit);
    final isTopRight = y >= _qr.moduleCount - _finderPatternLimit &&
        (x < _finderPatternLimit);
    return isTopLeft || isBottomLeft || isTopRight;
  }

  void _drawFinderPatternItem(
    FinderPatternPosition position,
    Canvas canvas,
    _PaintMetrics metrics,
  ) {
    final eyeSize =
        (_finderPatternLimit * metrics.pixelSize) +
            (_finderPatternLimit - 1) * metrics.gapSize;
    final farEdge = (metrics.inset + metrics.innerContentSize) - eyeSize;

    final Offset offset;
    if (position == FinderPatternPosition.topLeft) {
      offset = Offset(metrics.inset, metrics.inset);
    } else if (position == FinderPatternPosition.bottomLeft) {
      offset = Offset(metrics.inset, farEdge);
    } else {
      offset = Offset(farEdge, metrics.inset);
    }

    final bounds = Rect.fromLTWH(offset.dx, offset.dy, eyeSize, eyeSize);
    // Colors and gradients, from the most to the least specific: the
    // eyeball's own, the eye's own, the one of the whole code.
    final ui.Shader? frameShader;
    final Color frameColor;
    if (eyeStyle.gradient != null) {
      frameShader = eyeStyle.gradient!.createShader(bounds);
      frameColor = _qrDefaultColor;
    } else if (gradient != null) {
      final qrBounds = Rect.fromLTWH(
        metrics.inset,
        metrics.inset,
        metrics.innerContentSize,
        metrics.innerContentSize,
      );
      frameShader = gradient!.createShader(qrBounds);
      frameColor = _qrDefaultColor;
    } else {
      frameShader = null;
      frameColor = eyeStyle.color ?? color;
    }
    final eyeballStyle = eyeStyle.eyeballStyle;
    final ui.Shader? dotShader;
    final Color dotColor;
    if (eyeballStyle?.gradient != null) {
      final dotBounds = bounds.deflate(2 * metrics.pixelSize);
      dotShader = eyeballStyle!.gradient!.createShader(dotBounds);
      dotColor = _qrDefaultColor;
    } else if (eyeballStyle?.color != null) {
      dotShader = null;
      dotColor = eyeballStyle!.color!;
    } else {
      dotShader = frameShader;
      dotColor = frameColor;
    }
    final framePaint = _eyeFramePaint
      ..style = PaintingStyle.fill
      ..strokeWidth = 0
      ..color = frameColor;
    if (frameShader != null) {
      framePaint.shader = frameShader;
    }
    final dotPaint = _eyeDotPaint
      ..style = PaintingStyle.fill
      ..strokeWidth = 0
      ..color = dotColor;
    if (dotShader != null) {
      dotPaint.shader = dotShader;
    }
    final gapPaint = _eyeGapPaint
      ..style = PaintingStyle.fill
      ..strokeWidth = 0
      ..color = emptyColor;
    _eyePainter.paint(
      canvas,
      QrEyeGeometry(
        position: position,
        bounds: bounds,
        moduleSize: metrics.pixelSize,
        color: frameColor,
        shader: frameShader,
        dotColor: dotColor,
        dotShader: dotShader,
        gapColor: emptyColor,
        dotShape: eyeballStyle?.shape,
        dotBorderRadius: eyeballStyle?.borderRadius,
        framePaint: framePaint,
        dotPaint: dotPaint,
        gapPaint: gapPaint,
      ),
    );
  }

  QrEyePainter get _eyePainter {
    final custom = eyeStyle.painter;
    if (custom != null) {
      return custom;
    }
    switch (eyeStyle.eyeShape) {
      case QrEyeShape.square:
        return eyeStyle.borderRadius == 0
            ? const QrSquareEyePainter()
            : QrSquareEyePainter(borderRadius: eyeStyle.borderRadius);
      case QrEyeShape.circle:
        return const QrCircleEyePainter();
    }
  }

  bool _hasOneNonZeroSide(Size size) => size.longestSide > 0;

  Size _scaledAspectSize(
    Size widgetSize,
    Size originalSize,
    Size? requestedSize,
  ) {
    if (requestedSize != null && !requestedSize.isEmpty) {
      return requestedSize;
    } else if (requestedSize != null && _hasOneNonZeroSide(requestedSize)) {
      final maxSide = requestedSize.longestSide;
      final ratio = maxSide / originalSize.longestSide;
      return Size(ratio * originalSize.width, ratio * originalSize.height);
    } else {
      final maxSide = 0.25 * widgetSize.shortestSide;
      final ratio = maxSide / originalSize.longestSide;
      return Size(ratio * originalSize.width, ratio * originalSize.height);
    }
  }

  void _drawImageOverlay(
    Canvas canvas,
    Offset position,
    Size size,
    QrEmbeddedImageStyle? style,
  ) {
    final paint = Paint()
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;
    if (style != null) {
      if (style.color != null) {
        paint.colorFilter = ColorFilter.mode(style.color!, BlendMode.srcATop);
      }
    }
    final srcSize = Size(
      embeddedImage!.width.toDouble(),
      embeddedImage!.height.toDouble(),
    );
    final src = Alignment.center.inscribe(srcSize, Offset.zero & srcSize);
    final dst = Alignment.center.inscribe(size, position & size);
    final clipShape = style?.clipShape ?? EmbeddedImageShape.none;
    if (clipShape != EmbeddedImageShape.none) {
      canvas.save();
      switch (clipShape) {
        case EmbeddedImageShape.circle:
          canvas.clipPath(Path()..addOval(dst));
          break;
        case EmbeddedImageShape.square:
          final radius = style?.borderRadius ?? 0;
          if (radius > 0) {
            canvas.clipRRect(
              RRect.fromRectAndRadius(dst, Radius.circular(radius)),
            );
          } else {
            canvas.clipRect(dst);
          }
          break;
        case EmbeddedImageShape.none:
          break;
      }
      canvas.drawImageRect(embeddedImage!, src, dst, paint);
      canvas.restore();
    } else {
      canvas.drawImageRect(embeddedImage!, src, dst, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldPainter) {
    if (oldPainter is QrPainter) {
      return errorCorrectionLevel != oldPainter.errorCorrectionLevel ||
          _calcVersion != oldPainter._calcVersion ||
          _qr != oldPainter._qr ||
          color != oldPainter.color ||
          emptyColor != oldPainter.emptyColor ||
          gradient != oldPainter.gradient ||
          padding != oldPainter.padding ||
          backgroundColor != oldPainter.backgroundColor ||
          gapless != oldPainter.gapless ||
          embeddedImage != oldPainter.embeddedImage ||
          embeddedImageStyle != oldPainter.embeddedImageStyle ||
          embeddedExclusionSize != oldPainter.embeddedExclusionSize ||
          textDirection != oldPainter.textDirection ||
          eyeStyle != oldPainter.eyeStyle ||
          dataModuleStyle != oldPainter.dataModuleStyle;
    }
    return true;
  }

  /// Returns a [ui.Picture] object containing the rendered QR code.
  ///
  /// Optionally fills [backgroundColor], applies [padding] (resolved using
  /// [textDirection]), and scales the drawing by [pixelRatio].
  ///
  /// The export [padding] is applied outside [paint], so it **adds to**
  /// [QrPainter.padding] when both are non-zero.
  ///
  /// Throws an [ArgumentError] if [size] or [pixelRatio] is not positive and
  /// finite, or if [padding] leaves no positive paintable area inside [size].
  ui.Picture toPicture(
    double size, {
    Color? backgroundColor,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    double pixelRatio = 1.0,
  }) {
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
    final hasPadding = !identical(padding, EdgeInsets.zero);
    final resolvedPadding =
        hasPadding ? padding.resolve(textDirection) : EdgeInsets.zero;
    final paintWidth = size - resolvedPadding.horizontal;
    final paintHeight = size - resolvedPadding.vertical;
    if (paintWidth <= 0 || paintHeight <= 0) {
      throw ArgumentError.value(
        padding,
        'padding',
        'size ($size) must be larger than the horizontal and vertical padding',
      );
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (pixelRatio != 1.0) {
      canvas.scale(pixelRatio, pixelRatio);
    }
    if (backgroundColor != null && backgroundColor.a > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size, size),
        Paint()..color = backgroundColor,
      );
    }
    final previousDirection = _exportTextDirection;
    _exportTextDirection = textDirection;
    try {
      if (resolvedPadding != EdgeInsets.zero) {
        canvas.save();
        canvas.translate(resolvedPadding.left, resolvedPadding.top);
        paint(canvas, Size(paintWidth, paintHeight));
        canvas.restore();
      } else {
        paint(canvas, Size(size, size));
      }
    } finally {
      _exportTextDirection = previousDirection;
    }
    return recorder.endRecording();
  }

  /// Returns the rendered QR code as a [ui.Image].
  ///
  /// The resulting image dimensions are `size * pixelRatio` (rounded to the
  /// nearest integer when [pixelRatio] is not `1.0`). Respects all configured
  /// styles including gradients, [emptyColor], embedded logo,
  /// [backgroundColor], and [padding]. Export [padding] **adds to**
  /// [QrPainter.padding] when both are non-zero.
  ///
  /// Throws an [ArgumentError] if [size], [pixelRatio], or [padding] is
  /// invalid (see [toPicture]). The caller is responsible for calling
  /// [ui.Image.dispose] on the returned image when done.
  Future<ui.Image> toImage(
    double size, {
    Color? backgroundColor,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    double pixelRatio = 1.0,
  }) async {
    final picture = toPicture(
      size,
      backgroundColor: backgroundColor,
      padding: padding,
      textDirection: textDirection,
      pixelRatio: pixelRatio,
    );
    final pixelDimension =
        pixelRatio == 1.0 ? size.toInt() : (size * pixelRatio).round();
    try {
      return await picture.toImage(pixelDimension, pixelDimension);
    } finally {
      picture.dispose();
    }
  }

  /// Returns the rendered QR code encoded as [ByteData] in the requested
  /// [format] (defaults to [ui.ImageByteFormat.png]).
  ///
  /// Respects all configured styles including gradients, [emptyColor], embedded
  /// logo, [backgroundColor], [padding] (which **adds to**
  /// [QrPainter.padding]), and [pixelRatio].
  ///
  /// Throws an [ArgumentError] if [size], [pixelRatio], or [padding] is
  /// invalid. Returns `null` only if [ui.Image.toByteData] fails to encode the
  /// image.
  Future<ByteData?> toImageData(
    double size, {
    ui.ImageByteFormat format = ui.ImageByteFormat.png,
    Color? backgroundColor,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    double pixelRatio = 1.0,
  }) async {
    final image = await toImage(
      size,
      backgroundColor: backgroundColor,
      padding: padding,
      textDirection: textDirection,
      pixelRatio: pixelRatio,
    );
    try {
      return await image.toByteData(format: format);
    } finally {
      image.dispose();
    }
  }

  /// Returns the rendered QR code encoded as PNG bytes ([Uint8List]).
  ///
  /// Respects all configured styles including gradients, [emptyColor], embedded
  /// logo, [backgroundColor], [padding] (which **adds to**
  /// [QrPainter.padding]), and [pixelRatio].
  ///
  /// Throws an [ArgumentError] if [size], [pixelRatio], or [padding] is
  /// invalid. Returns `null` only if PNG encoding in [ui.Image.toByteData]
  /// returns `null`.
  Future<Uint8List?> toPngBytes(
    double size, {
    Color? backgroundColor,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    double pixelRatio = 1.0,
  }) async {
    final data = await toImageData(
      size,
      format: ui.ImageByteFormat.png,
      backgroundColor: backgroundColor,
      padding: padding,
      textDirection: textDirection,
      pixelRatio: pixelRatio,
    );
    if (data == null) {
      return null;
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}

class _PaintMetrics {
  _PaintMetrics({
    required this.containerSize,
    required this.gapSize,
    required this.moduleCount,
  }) {
    _calculateMetrics();
  }

  final int moduleCount;
  final double containerSize;
  final double gapSize;

  late final double _pixelSize;
  double get pixelSize => _pixelSize;

  late final double _innerContentSize;
  double get innerContentSize => _innerContentSize;

  late final double _inset;
  double get inset => _inset;

  void _calculateMetrics() {
    final gapTotal = (moduleCount - 1) * gapSize;
    final pixelSize = (containerSize - gapTotal) / moduleCount;
    // The module size is not rounded: a rounded size can make the code bigger
    // than its container, which cuts the edges (and the eyes) of the code.
    _pixelSize = pixelSize;
    _innerContentSize = (_pixelSize * moduleCount) + gapTotal;
    _inset = (containerSize - _innerContentSize) / 2;
  }
}
