/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:qr/qr.dart';

import 'errors.dart';
import 'paint_cache.dart';
import 'qr_versions.dart';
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
    this.eyeStyle = const QrEyeStyle(),
    this.dataModuleStyle = const QrDataModuleStyle(),
    this.gradient,
  }) : assert(
        QrVersions.isSupportedVersion(version),
        'QR code version $version is not supported',
        ) {
    _init(data);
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
    this.eyeStyle = const QrEyeStyle(),
    this.dataModuleStyle = const QrDataModuleStyle(),
    this.gradient,
  })  : _qr = qr,
        version = qr.typeNumber,
        errorCorrectionLevel = qr.errorCorrectLevel {
    _calcVersion = version;
    _initPaints();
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

  /// Styling option for QR Eye ball and frame.
  final QrEyeStyle eyeStyle;

  /// Styling option for QR data module.
  final QrDataModuleStyle dataModuleStyle;

  /// The base QR code data
  QrCode? _qr;

  /// QR Image renderer
  late QrImage _qrImage;

  /// This is the version (after calculating) that we will use if the user has
  /// requested the 'auto' version.
  late final int _calcVersion;

  /// The size of the 'gap' between the pixels
  final double _gapSize = 0.25;

  /// Cache for all of the [Paint] objects.
  final PaintCache _paintCache = PaintCache();

  void _init(String data) {
    if (!QrVersions.isSupportedVersion(version)) {
      throw QrUnsupportedVersionException(version);
    }
    // configure and make the QR code data
    final validationResult = QrValidator.validate(
      data: data,
      version: version,
      errorCorrectionLevel: errorCorrectionLevel,
    );
    if (!validationResult.isValid) {
      throw validationResult.error!;
    }
    _qr = validationResult.qrCode;
    _calcVersion = _qr!.typeNumber;
    _initPaints();
  }

  void _initPaints() {
    // Initialize `QrImage` for rendering
    _qrImage = QrImage(_qr!);
    // Cache the pixel paint object. For now there is only one but we might
    // expand it to multiple later (e.g.: different colours).
    _paintCache.cache(
      Paint()..style = PaintingStyle.fill,
      QrCodeElement.codePixel,
    );
    // Cache the empty pixel paint object. Empty color is deprecated and will go
    // away.
    _paintCache.cache(
      Paint()..style = PaintingStyle.fill,
      QrCodeElement.codePixelEmpty,
    );
    // Cache the finder pattern painters. We'll keep one for each one in case
    // we want to provide customization options later.
    for (final position in FinderPatternPosition.values) {
      _paintCache.cache(
        Paint()..style = PaintingStyle.stroke,
        QrCodeElement.finderPatternOuter,
        position: position,
      );
      _paintCache.cache(
        Paint()..style = PaintingStyle.stroke,
        QrCodeElement.finderPatternInner,
        position: position,
      );
      _paintCache.cache(
        Paint()..style = PaintingStyle.fill,
        QrCodeElement.finderPatternDot,
        position: position,
      );
    }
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

    final paintMetrics = _PaintMetrics(
      containerSize: size.shortestSide,
      moduleCount: _qr!.moduleCount,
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

    final gap = !gapless ? _gapSize : 0;
    // get the painters for the pixel information
    final pixelPaint = _paintCache.firstPaint(QrCodeElement.codePixel)!;
    final moduleGradient = dataModuleStyle.gradient ?? gradient;
    if (moduleGradient != null) {
      final qrBounds = Rect.fromLTWH(
        paintMetrics.inset,
        paintMetrics.inset,
        paintMetrics.innerContentSize,
        paintMetrics.innerContentSize,
      );
      pixelPaint
        ..shader = moduleGradient.createShader(qrBounds)
        ..color = _qrDefaultColor;
    } else {
      pixelPaint
        ..shader = null
        ..color = dataModuleStyle.color ?? color;
    }

    final emptyPixelPaint = _paintCache
        .firstPaint(QrCodeElement.codePixelEmpty);
    emptyPixelPaint!.color = emptyColor;
    final hasEmptyColor = emptyColor.a > 0;

    final borderRadius = Radius
        .circular(dataModuleStyle.borderRadius);
    final outsideBorderRadius = Radius
        .circular(dataModuleStyle.outsideBorderRadius);
    final isRoundedOutsideCorners = dataModuleStyle.roundedOutsideCorners;

    for (var x = 0; x < _qr!.moduleCount; x++) {
      for (var y = 0; y < _qr!.moduleCount; y++) {
        // draw the finder patterns independently
        if (_isFinderPatternPosition(x, y)) {
          continue;
        }
        final isDark = _qrImage.isDark(y, x);
        if (!isDark && !hasEmptyColor && !isRoundedOutsideCorners) {
          continue;
        }
        // Check safe area against the un-tweaked module cell so gapless
        // sub-pixel extensions do not asymmetrically clip neighboring modules.
        final cellRect = _createModuleCellRect(paintMetrics, x, y, gap);
        if (_isInSafeArea(
          cellRect,
          safeAreaRect,
          circular: useCircularSafeArea,
        )) {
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
            switch (dataModuleStyle.dataModuleShape) {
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
              dataModuleStyle.dataModuleShape == QrDataModuleShape.square &&
              dataModuleStyle.borderRadius > 0) {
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

            final roundedRect = RRect.fromRectAndCorners(
              squareRect,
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
                Path()..addRect(squareRect),
                Path()
                  ..addRRect(roundedRect)
                  ..close(),
              ),
              pixelPaint,
            );
          }
          continue;
        }
        switch (dataModuleStyle.dataModuleShape) {
          case QrDataModuleShape.square:
            if (dataModuleStyle.borderRadius > 0) {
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
                topLeft: isDarkTop || isDarkLeft ? Radius.zero : borderRadius,
                topRight: isDarkTop || isDarkRight ? Radius.zero : borderRadius,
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
          default:
            final roundedRect = RRect.fromRectAndRadius(
              squareRect,
              Radius.circular(squareRect.width / 2),
            );
            canvas.drawRRect(roundedRect, pixelPaint);
            break;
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

    final xIsContains = x >= 0 && x <= maxIndexPixel;
    final yIsContains = y >= 0 && y <= maxIndexPixel;
    final circular = _useCircularSafeArea;

    return xIsContains && yIsContains
        ? _qrImage.isDark(y, x) &&
            !_isInSafeArea(
              _createModuleCellRect(paintMetrics, x, y, gap),
              safeAreaRect,
              circular: circular,
            )
        : false;
  }

  bool get _useCircularSafeArea =>
      embeddedImageStyle.embeddedImageShape == EmbeddedImageShape.circle ||
      embeddedImageStyle.clipShape == EmbeddedImageShape.circle;

  Rect _computeSafeAreaRect(
    Size canvasSize,
    Size overlaySize,
    QrEmbeddedImageStyle style,
  ) {
    final scaledWidth = overlaySize.width * style.safeAreaMultiplier;
    final scaledHeight = overlaySize.height * style.safeAreaMultiplier;
    final left =
        (canvasSize.width - scaledWidth) / 2.0 - style.safeAreaPadding.left;
    final top =
        (canvasSize.height - scaledHeight) / 2.0 - style.safeAreaPadding.top;
    return Rect.fromLTWH(
      left,
      top,
      scaledWidth + style.safeAreaPadding.horizontal,
      scaledHeight + style.safeAreaPadding.vertical,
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
    if (gapless &&
        _hasAdjacentHorizontalPixel(x, y, _qr!.moduleCount) &&
        !_isInSafeArea(
          _createModuleCellRect(paintMetrics, x + 1, y, gap),
          safeAreaRect,
          circular: circularSafeArea,
        )) {
      pixelHTweak = 0.5;
    }
    if (gapless &&
        _hasAdjacentVerticalPixel(x, y, _qr!.moduleCount) &&
        !_isInSafeArea(
          _createModuleCellRect(paintMetrics, x, y + 1, gap),
          safeAreaRect,
          circular: circularSafeArea,
        )) {
      pixelVTweak = 0.5;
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
    if (gapless &&
        x + 1 < _qr!.moduleCount &&
        !_isFinderPatternPosition(x + 1, y) &&
        !_qrImage.isDark(y, x + 1) &&
        !_isInSafeArea(
          _createModuleCellRect(paintMetrics, x + 1, y, gap),
          safeAreaRect,
          circular: circularSafeArea,
        )) {
      pixelHTweak = 0.5;
    }
    if (gapless &&
        y + 1 < _qr!.moduleCount &&
        !_isFinderPatternPosition(x, y + 1) &&
        !_qrImage.isDark(y + 1, x) &&
        !_isInSafeArea(
          _createModuleCellRect(paintMetrics, x, y + 1, gap),
          safeAreaRect,
          circular: circularSafeArea,
        )) {
      pixelVTweak = 0.5;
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
        (x >= _qr!.moduleCount - _finderPatternLimit);
    final isTopRight = y >= _qr!.moduleCount - _finderPatternLimit &&
        (x < _finderPatternLimit);
    return isTopLeft || isBottomLeft || isTopRight;
  }

  void _drawFinderPatternItem(
    FinderPatternPosition position,
    Canvas canvas,
    _PaintMetrics metrics,
  ) {
    final totalGap = (_finderPatternLimit - 1) * metrics.gapSize;
    final radius =
        ((_finderPatternLimit * metrics.pixelSize) + totalGap) -
            metrics.pixelSize;
    final strokeAdjust = metrics.pixelSize / 2.0;
    final edgePos =
        (metrics.inset + metrics.innerContentSize) - (radius + strokeAdjust);

    Offset offset;
    if (position == FinderPatternPosition.topLeft) {
      offset =
          Offset(metrics.inset + strokeAdjust, metrics.inset + strokeAdjust);
    } else if (position == FinderPatternPosition.bottomLeft) {
      offset = Offset(metrics.inset + strokeAdjust, edgePos);
    } else {
      offset = Offset(edgePos, metrics.inset + strokeAdjust);
    }

    // configure the paints
    final eyeBounds = Rect.fromLTWH(
      offset.dx - strokeAdjust,
      offset.dy - strokeAdjust,
      radius + metrics.pixelSize,
      radius + metrics.pixelSize,
    );
    final qrBounds = Rect.fromLTWH(
      metrics.inset,
      metrics.inset,
      metrics.innerContentSize,
      metrics.innerContentSize,
    );
    final ui.Shader? eyeShader;
    final Color eyeColor;
    if (eyeStyle.gradient != null) {
      eyeShader = eyeStyle.gradient!.createShader(eyeBounds);
      eyeColor = _qrDefaultColor;
    } else if (gradient != null) {
      eyeShader = gradient!.createShader(qrBounds);
      eyeColor = _qrDefaultColor;
    } else {
      eyeShader = null;
      eyeColor = eyeStyle.color ?? color;
    }

    final outerPaint = _paintCache.firstPaint(
      QrCodeElement.finderPatternOuter,
      position: position,
    )!;
    outerPaint
      ..strokeWidth = metrics.pixelSize
      ..shader = eyeShader
      ..color = eyeColor;

    final innerPaint = _paintCache
        .firstPaint(QrCodeElement.finderPatternInner, position: position)!;
    innerPaint.strokeWidth = metrics.pixelSize;
    innerPaint.color = emptyColor;

    final outerRect = Rect.fromLTWH(offset.dx, offset.dy, radius, radius);

    final innerRadius = radius - (2 * metrics.pixelSize);
    final innerRect = Rect.fromLTWH(
      offset.dx + metrics.pixelSize,
      offset.dy + metrics.pixelSize,
      innerRadius,
      innerRadius,
    );

    final gap = metrics.pixelSize * 2;
    final dotSize = radius - gap - (2 * strokeAdjust);
    final dotRect = Rect.fromLTWH(
      offset.dx + metrics.pixelSize + strokeAdjust,
      offset.dy + metrics.pixelSize + strokeAdjust,
      dotSize,
      dotSize,
    );

    final dotPaint = _paintCache.firstPaint(
      QrCodeElement.finderPatternDot,
      position: position,
    )!;
    final eyeballStyle = eyeStyle.eyeballStyle;
    final ui.Shader? dotShader;
    final Color dotColor;
    if (eyeballStyle?.gradient != null) {
      dotShader = eyeballStyle!.gradient!.createShader(dotRect);
      dotColor = _qrDefaultColor;
    } else if (eyeballStyle?.color != null) {
      dotShader = null;
      dotColor = eyeballStyle!.color!;
    } else {
      dotShader = eyeShader;
      dotColor = eyeColor;
    }
    dotPaint
      ..shader = dotShader
      ..color = dotColor;

    switch (eyeStyle.eyeShape) {
      case QrEyeShape.square:
        if (eyeStyle.borderRadius > 0) {
          final roundedOuterStrokeRect = RRect.fromRectAndRadius(
            outerRect,
            Radius.circular(eyeStyle.borderRadius),
          );
          canvas.drawRRect(roundedOuterStrokeRect, outerPaint);
          canvas.drawRect(innerRect, innerPaint);
        } else {
          canvas.drawRect(outerRect, outerPaint);
          canvas.drawRect(innerRect, innerPaint);
        }
        break;
      case QrEyeShape.circle:
        final roundedOuterStrokeRect =
            RRect.fromRectAndRadius(outerRect, Radius.circular(radius));
        canvas.drawRRect(roundedOuterStrokeRect, outerPaint);

        final roundedInnerStrokeRect =
            RRect.fromRectAndRadius(innerRect, Radius.circular(innerRadius));
        canvas.drawRRect(roundedInnerStrokeRect, innerPaint);
        break;
    }

    final effectiveDotShape = eyeballStyle?.shape ?? eyeStyle.eyeShape;
    switch (effectiveDotShape) {
      case QrEyeShape.square:
        final effectiveDotRadius =
            eyeballStyle?.borderRadius ?? (eyeStyle.borderRadius / 2);
        if (effectiveDotRadius > 0) {
          final roundedDotStrokeRect = RRect.fromRectAndRadius(
            dotRect,
            Radius.circular(effectiveDotRadius),
          );
          canvas.drawRRect(roundedDotStrokeRect, dotPaint);
        } else {
          canvas.drawRect(dotRect, dotPaint);
        }
        break;
      case QrEyeShape.circle:
        final roundedDotStrokeRect =
            RRect.fromRectAndRadius(dotRect, Radius.circular(dotSize));
        canvas.drawRRect(roundedDotStrokeRect, dotPaint);
        break;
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
          gapless != oldPainter.gapless ||
          embeddedImage != oldPainter.embeddedImage ||
          embeddedImageStyle != oldPainter.embeddedImageStyle ||
          embeddedExclusionSize != oldPainter.embeddedExclusionSize ||
          eyeStyle != oldPainter.eyeStyle ||
          dataModuleStyle != oldPainter.dataModuleStyle ||
          gradient != oldPainter.gradient;
    }
    return true;
  }

  /// Returns a [ui.Picture] object containing the rendered QR code.
  ///
  /// Optionally fills [backgroundColor], applies [padding] (resolved using
  /// [textDirection]), and scales the drawing by [pixelRatio].
  ui.Picture toPicture(
    double size, {
    Color? backgroundColor,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    TextDirection textDirection = TextDirection.ltr,
    double pixelRatio = 1.0,
  }) {
    assert(size > 0, 'size must be greater than 0');
    assert(pixelRatio > 0, 'pixelRatio must be greater than 0');
    final resolvedPadding = padding.resolve(textDirection);
    final paintWidth = size - resolvedPadding.horizontal;
    final paintHeight = size - resolvedPadding.vertical;
    assert(
      paintWidth > 0 && paintHeight > 0,
      'size must be larger than the horizontal and vertical padding',
    );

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
    if (resolvedPadding != EdgeInsets.zero) {
      canvas.save();
      canvas.translate(resolvedPadding.left, resolvedPadding.top);
      paint(canvas, Size(paintWidth, paintHeight));
      canvas.restore();
    } else {
      paint(canvas, Size(size, size));
    }
    return recorder.endRecording();
  }

  /// Returns the rendered QR code as a [ui.Image].
  ///
  /// The resulting image dimensions are `size * pixelRatio` (rounded to the
  /// nearest integer when [pixelRatio] is not `1.0`). Respects all configured
  /// styles including gradients, [emptyColor], embedded logo,
  /// [backgroundColor], and [padding]. The caller is responsible for calling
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
  /// logo, [backgroundColor], [padding], and [pixelRatio].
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
  /// logo, [backgroundColor], [padding], and [pixelRatio].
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
    _pixelSize = (pixelSize * 2).roundToDouble() / 2;
    _innerContentSize = (_pixelSize * moduleCount) + gapTotal;
    _inset = (containerSize - _innerContentSize) / 2;
  }
}
