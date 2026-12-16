/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 *
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'package:flutter/widgets.dart';

import 'shapes.dart';

/// Represents a specific element / part of a QR code. This is used to isolate
/// the different parts so that we can style and modify specific parts
/// independently.
enum QrCodeElement {
  /// The 'stroke' / outer square of the QR code finder pattern element.
  finderPatternOuter,

  /// The inner/in-between square of the QR code finder pattern element.
  finderPatternInner,

  /// The "dot" square of the QR code finder pattern element.
  finderPatternDot,

  /// The individual pixels of the QR code
  codePixel,

  /// The "empty" pixels of the QR code
  codePixelEmpty,
}

/// Enumeration representing the three finder pattern (square 'eye') locations.
enum FinderPatternPosition {
  /// The top left position.
  topLeft,

  /// The top right position.
  topRight,

  /// The bottom left position.
  bottomLeft,
}

/// Enumeration representing the finder pattern eye's shape.
enum QrEyeShape {
  /// Use square eye frame.
  square,

  /// Use circular eye frame.
  circle,
}

/// Enumeration representing the shape of Data modules inside QR.
enum QrDataModuleShape {
  /// Use square dots.
  square,

  /// Use circular dots.
  circle,
}

/// Enumeration representing the shape behind embedded picture
enum EmbeddedImageShape {
  /// Disable
  none,

  /// Use square.
  square,

  /// Use circular.
  circle,
}

/// Styling options for the inner dot ("eyeball") of a finder pattern eye,
/// independent of the outer eye frame.
@immutable
class QrEyeballStyle {
  /// Create a new set of styling options for finder pattern eyeballs.
  const QrEyeballStyle({
    this.shape,
    this.color,
    this.gradient,
    this.borderRadius,
  });

  /// Shape of the eyeball. When `null`, inherits [QrEyeStyle.eyeShape].
  final QrEyeShape? shape;

  /// Color of the eyeball.
  ///
  /// When provided without [gradient], overrides [QrEyeStyle.color],
  /// [QrEyeStyle.gradient], and any global QR gradient for the eyeball.
  final Color? color;

  /// Optional gradient applied to the eyeball, mapped to each eyeball's bounds.
  ///
  /// When `null` and [color] is also `null`, inherits [QrEyeStyle.gradient] or
  /// the global QR gradient.
  final Gradient? gradient;

  /// Corner radius used when [shape] resolves to [QrEyeShape.square].
  ///
  /// When `null`, inherits half of [QrEyeStyle.borderRadius].
  final double? borderRadius;

  @override
  int get hashCode => Object.hash(shape, color, gradient, borderRadius);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is QrEyeballStyle) {
      return shape == other.shape &&
          color == other.color &&
          gradient == other.gradient &&
          borderRadius == other.borderRadius;
    }
    return false;
  }
}

/// Styling options for finder pattern eye.
@immutable
class QrEyeStyle {
  /// Create a new set of styling options for QR Eye.
  const QrEyeStyle({
    this.eyeShape = QrEyeShape.square,
    this.color,
    this.borderRadius = 0,
    this.painter,
    this.gradient,
    this.eyeballStyle,
  });

  /// Eye shape.
  final QrEyeShape eyeShape;

  /// Color to tint the eye.
  final Color? color;

  /// Border radius.
  final double borderRadius;

  /// Draws the eyes with this painter. When it is set it replaces [eyeShape]
  /// and [borderRadius], so use it to get any other shape.
  final QrEyePainter? painter;

  /// Optional gradient applied to the finder pattern eyes.
  ///
  /// When provided, takes precedence over [color] and any global QR gradient,
  /// and is mapped to each eye's bounding box.
  final Gradient? gradient;

  /// Optional styling overrides for the inner eyeball dot of each finder
  /// pattern eye, independent of the outer frame.
  final QrEyeballStyle? eyeballStyle;

  @override
  int get hashCode => Object.hash(
        eyeShape,
        color,
        borderRadius,
        painter,
        gradient,
        eyeballStyle,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is QrEyeStyle) {
      return eyeShape == other.eyeShape &&
          color == other.color &&
          borderRadius == other.borderRadius &&
          painter == other.painter &&
          gradient == other.gradient &&
          eyeballStyle == other.eyeballStyle;
    }
    return false;
  }
}

/// Styling options for data module.
@immutable
class QrDataModuleStyle {
  /// Create a new set of styling options for data modules.
  const QrDataModuleStyle({
    this.dataModuleShape = QrDataModuleShape.square,
    this.color,
    this.borderRadius = 0,
    this.roundedOutsideCorners = false,
    this._outsideBorderRadius,
    this.painter,
    this.gradient,
  });

  /// Data module shape.
  final QrDataModuleShape dataModuleShape;

  /// Color to tint the data modules.
  final Color? color;

  /// Border radius.
  final double borderRadius;

  /// Draws every data module with this painter. When it is set it replaces
  /// [dataModuleShape], [borderRadius] and the rounded outside corners, so use
  /// it to get any other shape.
  final QrDataModulePainter? painter;
  /// Optional gradient applied to the QR data modules.
  ///
  /// When provided, takes precedence over [color] and any global QR gradient,
  /// and is mapped across the QR matrix bounds.
  final Gradient? gradient;

  /// Only [QrDataModuleShape.square]
  /// true for rounded outside corners
  final bool roundedOutsideCorners;

  /// Only [QrDataModuleShape.square]
  /// Border radius for outside corners
  final double? _outsideBorderRadius;

  /// if [roundedOutsideCorners] == true, then by default use [borderRadius]
  /// [_outsideBorderRadius] <= [borderRadius]
  /// Get border radius for outside corners
  double get outsideBorderRadius {
    if (roundedOutsideCorners) {
      final outside = _outsideBorderRadius;
      return outside != null && outside < borderRadius ? outside : borderRadius;
    }
    return 0;
  }

  @override
  int get hashCode => Object.hash(
        dataModuleShape,
        color,
        borderRadius,
        roundedOutsideCorners,
        _outsideBorderRadius,
        painter,
        gradient,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is QrDataModuleStyle) {
      return dataModuleShape == other.dataModuleShape &&
          color == other.color &&
          borderRadius == other.borderRadius &&
          roundedOutsideCorners == other.roundedOutsideCorners &&
          _outsideBorderRadius == other._outsideBorderRadius &&
          painter == other.painter &&
          gradient == other.gradient;
    }
    return false;
  }
}

/// Styling options for any embedded image or widget overlay.
@immutable
class QrEmbeddedImageStyle {
  /// Create a new set of styling options for an embedded overlay.
  const QrEmbeddedImageStyle({
    this.size,
    this.color,
    this.safeArea = false,
    this.safeAreaMultiplier = 1,
    this.safeAreaPadding = EdgeInsets.zero,
    this.embeddedImageShape = EmbeddedImageShape.none,
    this.clipShape = EmbeddedImageShape.none,
    this.shapeColor,
    this.borderRadius = 0,
  }) : assert(
          safeAreaMultiplier >= 0,
          'safeAreaMultiplier must be non-negative',
        );

  /// The size of the image. If one dimension is zero then the other dimension
  /// will be used to scale the zero dimension based on the original image
  /// size.
  final Size? size;

  /// Color to tint the image.
  final Color? color;

  /// When `true`, data modules overlapping the embedded overlay's safe area
  /// are not painted, creating a clean cutout behind the logo.
  ///
  /// When enabling this option, consider using error correction level `M`,
  /// `Q`, or `H` so the QR code remains reliably scannable.
  final bool safeArea;

  /// Multiplier applied to the overlay dimensions to size the [safeArea]
  /// cutout. Defaults to `1`.
  final double safeAreaMultiplier;

  /// Extra margin in logical pixels added around the scaled [safeArea] cutout.
  ///
  /// Accepts any [EdgeInsetsGeometry], including [EdgeInsetsDirectional],
  /// which is resolved using the painter's [TextDirection] (or the ambient
  /// [Directionality] in `QrImageView`). Defaults to [EdgeInsets.zero]. Only
  /// takes effect when [safeArea] is `true`.
  final EdgeInsetsGeometry safeAreaPadding;

  /// Optional background shape drawn behind the embedded image.
  ///
  /// Setting this to [EmbeddedImageShape.circle] only changes the backing
  /// shape; the [safeArea] cutout remains rectangular (matching `qr_flutter`
  /// 4.1.0) unless [clipShape] is also set to [EmbeddedImageShape.circle].
  final EmbeddedImageShape embeddedImageShape;

  /// Optional clip shape applied to the embedded image or widget itself.
  ///
  /// Defaults to [EmbeddedImageShape.none] (unclipped). Use
  /// [EmbeddedImageShape.circle] for a circular avatar-style logo, or
  /// [EmbeddedImageShape.square] together with [borderRadius] for rounded
  /// corners. When combined with [safeArea], [EmbeddedImageShape.circle] also
  /// shapes the cutout as a circle.
  final EmbeddedImageShape clipShape;

  /// Corner radius for [EmbeddedImageShape.square] backgrounds and clips.
  final double borderRadius;

  /// Fill color for [embeddedImageShape].
  final Color? shapeColor;

  /// Check to see if the style object has a non-null, non-zero size.
  bool get hasDefinedSize => size != null && size!.longestSide > 0;

  @override
  int get hashCode => Object.hash(
        size,
        color,
        safeArea,
        safeAreaMultiplier,
        safeAreaPadding,
        embeddedImageShape,
        clipShape,
        shapeColor,
        borderRadius,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is QrEmbeddedImageStyle) {
      return size == other.size &&
          color == other.color &&
          safeArea == other.safeArea &&
          safeAreaMultiplier == other.safeAreaMultiplier &&
          safeAreaPadding == other.safeAreaPadding &&
          embeddedImageShape == other.embeddedImageShape &&
          clipShape == other.clipShape &&
          shapeColor == other.shapeColor &&
          borderRadius == other.borderRadius;
    }
    return false;
  }
}
