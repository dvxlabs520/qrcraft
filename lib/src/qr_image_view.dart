/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'input_too_long_exception.dart';
import 'qr_code.dart';
import 'qr_error_correct_level.dart';
import 'qr_exporter.dart';
import 'qr_painter.dart';
import 'qr_versions.dart';
import 'types.dart';
import 'validator.dart';

/// A widget that shows a QR code.
class QrImageView extends StatefulWidget {
  /// Create a new QR code using the [String] data and the passed options (or
  /// using the default options).
  QrImageView({
    required String data,
    super.key,
    this.size,
    this.padding = const EdgeInsets.all(10.0),
    this.backgroundColor = const Color(0x00000000),
    this.emptyColor,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    this.foregroundColor = const Color(0xFF000000),
    this.version = QrVersions.auto,
    this.errorCorrectionLevel = QrErrorCorrectLevel.L,
    this.errorStateBuilder,
    this.constrainErrorBounds = true,
    this.gapless = true,
    this.embeddedImage,
    this.embeddedWidget,
    this.embeddedImageStyle = const QrEmbeddedImageStyle(),
    this.semanticsLabel = 'qr code',
    this.eyeStyle = const QrEyeStyle(
      eyeShape: QrEyeShape.square,
    ),
    this.dataModuleStyle = const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
    ),
    this.embeddedImageEmitsError = false,
    this.gradient,
  })  : assert(
          QrVersions.isSupportedVersion(version),
          'QR code version $version is not supported',
        ),
        assert(
          embeddedImage == null || embeddedWidget == null,
          'Cannot provide both embeddedImage and embeddedWidget',
        ),
        // ignore: prefer_initializing_formals
        _data = data,
        _bytes = null,
        _qrCode = null;

  /// Create a new QR code using binary [data] and the passed options (or
  /// using the default options). The bytes are stored as they are, so any
  /// content works (not only text).
  QrImageView.fromBytes({
    required Uint8List data,
    super.key,
    this.size,
    this.padding = const EdgeInsets.all(10.0),
    this.backgroundColor = const Color(0x00000000),
    this.emptyColor,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    this.foregroundColor = const Color(0xFF000000),
    this.version = QrVersions.auto,
    this.errorCorrectionLevel = QrErrorCorrectLevel.L,
    this.errorStateBuilder,
    this.constrainErrorBounds = true,
    this.gapless = true,
    this.embeddedImage,
    this.embeddedWidget,
    this.embeddedImageStyle = const QrEmbeddedImageStyle(),
    this.semanticsLabel = 'qr code',
    this.eyeStyle = const QrEyeStyle(
      eyeShape: QrEyeShape.square,
    ),
    this.dataModuleStyle = const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
    ),
    this.embeddedImageEmitsError = false,
    this.gradient,
  })  : assert(
          QrVersions.isSupportedVersion(version),
          'QR code version $version is not supported',
        ),
        assert(
          embeddedImage == null || embeddedWidget == null,
          'Cannot provide both embeddedImage and embeddedWidget',
        ),
        _data = null,
        _bytes = data,
        _qrCode = null;

  /// Create a new QR code using the [QrCode] data and the passed options (or
  /// using the default options).
  QrImageView.withQr({
    required QrCode qr,
    super.key,
    this.size,
    this.padding = const EdgeInsets.all(10.0),
    this.backgroundColor = const Color(0x00000000),
    this.emptyColor,
    @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
    this.foregroundColor = const Color(0xFF000000),
    this.version = QrVersions.auto,
    this.errorCorrectionLevel = QrErrorCorrectLevel.L,
    this.errorStateBuilder,
    this.constrainErrorBounds = true,
    this.gapless = true,
    this.embeddedImage,
    this.embeddedWidget,
    this.embeddedImageStyle = const QrEmbeddedImageStyle(),
    this.semanticsLabel = 'qr code',
    this.eyeStyle = const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: Color(0xFF000000),
    ),
    this.dataModuleStyle = const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: Color(0xFF000000),
    ),
    this.embeddedImageEmitsError = false,
    this.gradient,
  })  : assert(
          QrVersions.isSupportedVersion(version),
          'QR code version $version is not supported',
        ),
        assert(
          embeddedImage == null || embeddedWidget == null,
          'Cannot provide both embeddedImage and embeddedWidget',
        ),
        _data = null,
        _bytes = null,
        _qrCode = qr;

  // The data passed to the widget
  final String? _data;

  // The binary data passed to the widget
  final Uint8List? _bytes;

  // The QR code data passed to the widget
  final QrCode? _qrCode;

  /// The background color of the final QR code widget.
  final Color backgroundColor;

  /// The color used to paint empty (light) modules of the QR code.
  ///
  /// When `null` (the default), empty modules are left transparent so
  /// [backgroundColor] shows through.
  final Color? emptyColor;

  /// The foreground color of the final QR code widget.
  @Deprecated('use colors in eyeStyle and dataModuleStyle instead')
  final Color foregroundColor;

  /// Optional global gradient applied to both data modules and finder pattern
  /// eyes unless overridden by [dataModuleStyle] or [eyeStyle].
  final Gradient? gradient;

  /// The QR code version to use.
  final int version;

  /// The QR code error correction level to use.
  final int errorCorrectionLevel;

  /// The external padding between the edge of the widget and the content.
  ///
  /// Accepts any [EdgeInsetsGeometry], including [EdgeInsetsDirectional],
  /// which is resolved using the ambient [Directionality].
  final EdgeInsetsGeometry padding;

  /// The intended size of the widget.
  final double? size;

  /// The callback that is executed in the event of an error so that you can
  /// interrogate the exception and construct an alternative view to present
  /// to your user.
  final QrErrorBuilder? errorStateBuilder;

  /// If `true` then the error widget will be constrained to the boundary of the
  /// QR widget if it had been valid. If `false` the error widget will grow to
  /// the size it needs. If the error widget is allowed to grow, your layout may
  /// jump around (depending on specifics).
  ///
  /// NOTE: Setting a [size] value will override this setting and both the
  /// content widget and error widget will adhere to the size value.
  final bool constrainErrorBounds;

  /// If set to false, each of the squares in the QR code will have a small
  /// gap. Default is true.
  final bool gapless;

  /// The image data to embed (as an overlay) in the QR code. The image will
  /// be added to the center of the QR code.
  final ImageProvider? embeddedImage;

  /// A custom widget to embed as a centered overlay in the QR code instead of
  /// [embeddedImage].
  ///
  /// Cannot be provided together with [embeddedImage]. Use
  /// [embeddedImageStyle] to configure its size (defaults to 25% of the QR
  /// area), clean cutout ([QrEmbeddedImageStyle.safeArea] and
  /// [QrEmbeddedImageStyle.safeAreaPadding]), background shape, and clipping
  /// ([QrEmbeddedImageStyle.clipShape]).
  final Widget? embeddedWidget;

  /// Styling options for the image overlay.
  final QrEmbeddedImageStyle embeddedImageStyle;

  /// If set to true and there is an error loading the embedded image, the
  /// [errorStateBuilder] callback will be called (if it is defined). If false,
  /// the widget will ignore the embedded image and just display the QR code.
  /// The default is false.
  final bool embeddedImageEmitsError;

  /// [semanticsLabel] will be used by screen readers to describe the content of
  /// the qr code.
  /// Default is 'qr code'.
  final String semanticsLabel;

  /// Styling option for QR Eye ball and frame.
  final QrEyeStyle eyeStyle;

  /// Styling option for QR data module.
  final QrDataModuleStyle dataModuleStyle;

  /// Exports this [QrImageView] configuration to a [ui.Image].
  ///
  /// Uses [size] if provided, otherwise falls back to [QrImageView.size].
  /// Respects [backgroundColor], [padding], [emptyColor], [gradient],
  /// [eyeStyle], [dataModuleStyle], [embeddedImage], and [embeddedImageStyle].
  ///
  /// Errors:
  /// - Throws [ArgumentError] if neither [size] nor [QrImageView.size] is
  ///   positive and finite, if [pixelRatio] is not positive and finite, or if
  ///   [padding] leaves no positive paintable area.
  /// - Throws [InputTooLongException] if the data does not fit in [version] at
  ///   [errorCorrectionLevel].
  /// - Propagates any image loading error from [embeddedImage].
  ///
  /// Note: when [embeddedWidget] is set, off-screen export renders the QR
  /// matrix (including the [QrEmbeddedImageStyle.safeArea] cutout if enabled)
  /// without rasterizing the live widget tree. Wrap [QrImageView] in a
  /// [RepaintBoundary] if you need to capture an interactive [embeddedWidget].
  Future<ui.Image> toImage({
    double? size,
    double pixelRatio = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    ImageConfiguration? imageConfiguration,
  }) async {
    final effectiveSize = size ?? this.size;
    if (effectiveSize == null ||
        !effectiveSize.isFinite ||
        effectiveSize <= 0) {
      throw ArgumentError(
        'Provide a positive size parameter or set QrImageView.size.',
      );
    }
    Size? exclusionSize;
    if (embeddedWidget != null) {
      final resolvedPadding = padding.resolve(textDirection);
      final paintWidth = (effectiveSize - resolvedPadding.horizontal)
          .clamp(0.0, double.infinity);
      final paintHeight = (effectiveSize - resolvedPadding.vertical)
          .clamp(0.0, double.infinity);
      final requested = embeddedImageStyle.size;
      if (requested != null && !requested.isEmpty) {
        exclusionSize = requested;
      } else if (requested != null && requested.longestSide > 0) {
        exclusionSize = Size.square(requested.longestSide);
      } else {
        exclusionSize = Size.square(
          0.25 * Size(paintWidth, paintHeight).shortestSide,
        );
      }
    }
    var qr = _qrCode;
    final bytes = _bytes;
    if (bytes != null) {
      final result = QrValidator.validateBytes(
        data: bytes,
        version: version,
        errorCorrectionLevel: errorCorrectionLevel,
      );
      if (!result.isValid) {
        throw result.error ?? StateError('The QR code could not be created');
      }
      qr = result.qrCode;
    }
    return QrExporter.toImage(
      size: effectiveSize,
      data: _data,
      qr: qr,
      pixelRatio: pixelRatio,
      version: version,
      errorCorrectionLevel: errorCorrectionLevel,
      backgroundColor: backgroundColor,
      emptyColor: emptyColor ?? const Color(0x00ffffff),
      padding: padding,
      textDirection: textDirection,
      gapless: gapless,
      embeddedImageProvider: embeddedImage,
      imageConfiguration: imageConfiguration,
      embeddedImageStyle: embeddedImageStyle,
      embeddedExclusionSize: exclusionSize,
      eyeStyle: eyeStyle,
      dataModuleStyle: dataModuleStyle,
      gradient: gradient,
      // ignore: deprecated_member_use_from_same_package
      color: foregroundColor,
    );
  }

  /// Exports this [QrImageView] configuration to [ByteData] in the given
  /// [format] (defaults to [ui.ImageByteFormat.png]).
  ///
  /// Propagates the same validation, argument, and image-loading errors as
  /// [toImage]. Returns `null` only if [ui.Image.toByteData] returns `null`.
  Future<ByteData?> toImageData({
    double? size,
    double pixelRatio = 1.0,
    ui.ImageByteFormat format = ui.ImageByteFormat.png,
    TextDirection textDirection = TextDirection.ltr,
    ImageConfiguration? imageConfiguration,
  }) async {
    final image = await toImage(
      size: size,
      pixelRatio: pixelRatio,
      textDirection: textDirection,
      imageConfiguration: imageConfiguration,
    );
    try {
      return await image.toByteData(format: format);
    } finally {
      image.dispose();
    }
  }

  /// Exports this [QrImageView] configuration directly to PNG bytes
  /// ([Uint8List]).
  ///
  /// Propagates the same validation, argument, and image-loading errors as
  /// [toImage]. Returns `null` only if PNG encoding in [ui.Image.toByteData]
  /// returns `null`.
  Future<Uint8List?> toPngBytes({
    double? size,
    double pixelRatio = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    ImageConfiguration? imageConfiguration,
  }) async {
    final data = await toImageData(
      size: size,
      pixelRatio: pixelRatio,
      format: ui.ImageByteFormat.png,
      textDirection: textDirection,
      imageConfiguration: imageConfiguration,
    );
    if (data == null) {
      return null;
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  State<QrImageView> createState() => _QrImageViewState();
}

class _QrImageViewState extends State<QrImageView> {
  /// The QR code string data.
  QrCode? _qr;

  /// The current validation status.
  late QrValidationResult _validationResult;

  Future<ui.Image>? _embeddedImageFuture;
  ImageProvider? _resolvedImageProvider;
  double? _resolvedDevicePixelRatio;
  ImageStream? _activeImageStream;
  ImageStreamListener? _activeStreamListener;
  ui.Image? _ownedEmbeddedImage;
  int _loadGeneration = 0;

  @override
  void didUpdateWidget(QrImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.embeddedImage != oldWidget.embeddedImage) {
      if (widget.embeddedImage == null) {
        _clearEmbeddedImage();
      } else {
        _invalidateEmbeddedImageFuture();
      }
    }
  }

  @override
  void dispose() {
    _clearEmbeddedImage();
    super.dispose();
  }

  void _removeActiveListener() {
    final stream = _activeImageStream;
    final listener = _activeStreamListener;
    if (stream != null && listener != null) {
      stream.removeListener(listener);
    }
    _activeImageStream = null;
    _activeStreamListener = null;
  }

  void _invalidateEmbeddedImageFuture() {
    _loadGeneration++;
    _removeActiveListener();
    _embeddedImageFuture = null;
    _resolvedImageProvider = null;
    _resolvedDevicePixelRatio = null;
  }

  void _clearEmbeddedImage() {
    _invalidateEmbeddedImageFuture();
    _ownedEmbeddedImage?.dispose();
    _ownedEmbeddedImage = null;
  }

  @override
  Widget build(BuildContext context) {
    if (widget._data != null) {
      _validationResult = QrValidator.validate(
        data: widget._data!,
        version: widget.version,
        errorCorrectionLevel: widget.errorCorrectionLevel,
      );
      _qr = _validationResult.isValid ? _validationResult.qrCode : null;
    } else if (widget._bytes != null) {
      _validationResult = QrValidator.validateBytes(
        data: widget._bytes!,
        version: widget.version,
        errorCorrectionLevel: widget.errorCorrectionLevel,
      );
      _qr = _validationResult.isValid ? _validationResult.qrCode : null;
    } else if (widget._qrCode != null) {
      _qr = widget._qrCode;
      _validationResult = _validatePrebuilt(widget._qrCode!);
      if (!_validationResult.isValid) {
        _qr = null;
      }
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // validation failed, show an error state widget if builder is present.
        if (!_validationResult.isValid) {
          return _errorWidget(context, constraints, _validationResult.error);
        }
        // no error, build the regular widget
        final widgetSize =
            widget.size ?? constraints.biggest.shortestSide;
        if (widget.embeddedImage != null) {
          // if requesting to embed an image then we need to load via a
          // FutureBuilder because the image provider will be async.
          return FutureBuilder<ui.Image>(
            future: _ensureEmbeddedImageFuture(context),
            builder: (ctx, snapshot) {
              if (snapshot.error != null) {
                debugPrint('snapshot error: ${snapshot.error}');
                return widget.embeddedImageEmitsError
                    ? _errorWidget(context, constraints, snapshot.error)
                    : _qrWidget(context, null, widgetSize);
              }
                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasData) {
                  final loadedImage = snapshot.data;
                  return _qrWidget(context, loadedImage, widgetSize);
                } else {
                  return Container();
                }
            },
          );
        } else {
          return _qrWidget(context, null, widgetSize);
        }
      },
    );
  }

  /// A [QrCode] made by the caller can hold more data than fits in it. That is
  /// only found when the modules are made, so do it here, where the error can
  /// still be shown with [QrImageView.errorStateBuilder].
  QrValidationResult _validatePrebuilt(QrCode qrCode) {
    try {
      QrImage(qrCode);
    } on InputTooLongException catch (error) {
      return QrValidationResult(
        status: QrValidationStatus.contentTooLong,
        error: error,
      );
    }
    return QrValidationResult(
      status: QrValidationStatus.valid,
      qrCode: qrCode,
    );
  }

  Size _resolveEmbeddedWidgetSize(Size paintSize) {
    final requested = widget.embeddedImageStyle.size;
    if (requested != null && !requested.isEmpty) {
      return requested;
    }
    if (requested != null && requested.longestSide > 0) {
      return Size.square(requested.longestSide);
    }
    return Size.square(0.25 * paintSize.shortestSide);
  }

  Widget _clipEmbeddedWidget(Widget child) {
    switch (widget.embeddedImageStyle.clipShape) {
      case EmbeddedImageShape.circle:
        return ClipOval(child: child);
      case EmbeddedImageShape.square:
        final radius = widget.embeddedImageStyle.borderRadius;
        if (radius > 0) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: child,
          );
        }
        return ClipRect(child: child);
      case EmbeddedImageShape.none:
        return child;
    }
  }

  Widget _qrWidget(BuildContext context, ui.Image? image, double edgeLength) {
    Size? exclusionSize;
    if (widget.embeddedWidget != null) {
      final resolvedPadding = widget.padding.resolve(
        Directionality.maybeOf(context),
      );
      final paintWidth =
          (edgeLength - resolvedPadding.horizontal).clamp(0.0, double.infinity);
      final paintHeight =
          (edgeLength - resolvedPadding.vertical).clamp(0.0, double.infinity);
      exclusionSize = _resolveEmbeddedWidgetSize(Size(paintWidth, paintHeight));
    }

    final painter = QrPainter.withQr(
      qr: _qr!,
      // ignore: deprecated_member_use_from_same_package
      color: widget.foregroundColor,
      emptyColor: widget.emptyColor ?? const Color(0x00ffffff),
      gapless: widget.gapless,
      embeddedImageStyle: widget.embeddedImageStyle,
      embeddedImage: image,
      embeddedExclusionSize: exclusionSize,
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      eyeStyle: widget.eyeStyle,
      dataModuleStyle: widget.dataModuleStyle,
      gradient: widget.gradient,
    );

    final Widget contentChild;
    if (widget.embeddedWidget != null) {
      contentChild = Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: painter)),
          SizedBox.fromSize(
            size: exclusionSize,
            child: _clipEmbeddedWidget(
              Center(child: widget.embeddedWidget),
            ),
          ),
        ],
      );
    } else {
      contentChild = CustomPaint(painter: painter);
    }

    return _QrContentView(
      edgeLength: edgeLength,
      backgroundColor: widget.backgroundColor,
      padding: widget.padding,
      semanticsLabel: widget.semanticsLabel,
      child: contentChild,
    );
  }

  Widget _errorWidget(
    BuildContext context,
    BoxConstraints constraints,
    Object? error,
  ) {
    final errorWidget = widget.errorStateBuilder == null
        ? Container()
        : widget.errorStateBuilder!(context, error);
    final errorSideLength = widget.constrainErrorBounds
        ? widget.size ?? constraints.biggest.shortestSide
        : constraints.biggest.longestSide;
    return _QrContentView(
      edgeLength: errorSideLength,
      backgroundColor: widget.backgroundColor,
      padding: widget.padding,
      semanticsLabel: widget.semanticsLabel,
      child: errorWidget,
    );
  }

  Future<ui.Image> _ensureEmbeddedImageFuture(BuildContext buildContext) {
    final provider = widget.embeddedImage!;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(buildContext) ?? 1.0;
    if (_embeddedImageFuture != null &&
        _resolvedImageProvider == provider &&
        _resolvedDevicePixelRatio == dpr) {
      return _embeddedImageFuture!;
    }

    _invalidateEmbeddedImageFuture();
    final generation = _loadGeneration;
    final completer = Completer<ui.Image>();
    final stream = provider.resolve(
      ImageConfiguration(devicePixelRatio: dpr),
    );

    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (_activeStreamListener == listener) {
          _activeImageStream = null;
          _activeStreamListener = null;
        }
        if (!mounted || generation != _loadGeneration) {
          info.dispose();
          return;
        }
        final cloned = info.image.clone();
        info.dispose();
        final previous = _ownedEmbeddedImage;
        _ownedEmbeddedImage = cloned;
        if (previous != null) {
          previous.dispose();
        }
        if (!completer.isCompleted) {
          completer.complete(cloned);
        }
      },
      onError: (err, stackTrace) {
        stream.removeListener(listener);
        if (_activeStreamListener == listener) {
          _activeImageStream = null;
          _activeStreamListener = null;
        }
        if (mounted &&
            generation == _loadGeneration &&
            !completer.isCompleted) {
          _ownedEmbeddedImage?.dispose();
          _ownedEmbeddedImage = null;
          completer.completeError(err, stackTrace);
        }
      },
    );

    _activeImageStream = stream;
    _activeStreamListener = listener;
    _resolvedImageProvider = provider;
    _resolvedDevicePixelRatio = dpr;
    _embeddedImageFuture = completer.future;
    stream.addListener(listener);
    return _embeddedImageFuture!;
  }
}

/// A function type to be called when any form of error occurs while
/// painting a [QrImageView].
typedef QrErrorBuilder = Widget Function(BuildContext context, Object? error);

class _QrContentView extends StatelessWidget {
  const _QrContentView({
    required this.edgeLength,
    required this.child,
    this.backgroundColor,
    this.padding,
    this.semanticsLabel,
  });

  /// The length of both edges (because it has to be a square).
  final double edgeLength;

  /// The background color of the containing widget.
  final Color? backgroundColor;

  /// The padding that surrounds the child widget.
  final EdgeInsetsGeometry? padding;

  /// The child widget.
  final Widget child;

  /// [semanticsLabel] will be used by screen readers to describe the content of
  /// the qr code.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      child: Container(
        width: edgeLength,
        height: edgeLength,
        color: backgroundColor,
        child: Padding(
          padding: padding!.resolve(Directionality.maybeOf(context)),
          child: child,
        ),
      ),
    );
  }
}
