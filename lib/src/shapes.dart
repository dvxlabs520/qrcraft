/*
 * qrcraft
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'types.dart';

/// Everything a [QrEyePainter] needs to know to draw one finder pattern (the
/// big square "eye" in three of the corners of a QR code).
///
/// An eye is 7 x 7 modules: a frame that is one module wide, a ring of one
/// module of gap and a dot of 3 x 3 modules in the middle.
@immutable
class QrEyeGeometry {
  /// Creates the description of one eye.
  const QrEyeGeometry({
    required this.position,
    required this.bounds,
    required this.moduleSize,
    required this.color,
    this.shader,
    Color? dotColor,
    ui.Shader? dotShader,
    this.gapColor = const Color(0x00000000),
    this.dotShape,
    this.dotBorderRadius,
    this._framePaint,
    this._dotPaint,
    this._gapPaint,
  })  : dotColor = dotColor ?? color,
        dotShader = dotColor == null && dotShader == null
            ? shader
            : dotShader;

  /// The corner of the code this eye is in.
  final FinderPatternPosition position;

  /// The square that the whole eye covers, in the coordinates of the canvas.
  final Rect bounds;

  /// The side of one module of the code, in logical pixels. The frame is one
  /// module wide, and the dot starts two modules inside [bounds].
  final double moduleSize;

  /// The color of the frame. When there is a [shader] the color is only the
  /// fallback, so paint with [framePaint] and not with the color alone.
  final Color color;

  /// The gradient of the frame, already sized for this eye (or for the whole
  /// code, when the gradient is the one of the whole code). `null` for a plain
  /// [color].
  final ui.Shader? shader;

  /// The color of the dot in the middle. It is the same as [color] unless it
  /// is set.
  final Color dotColor;

  /// The gradient of the dot in the middle. It is the one of the frame unless
  /// the eyeball has its own color or gradient ([QrEyeballStyle]).
  final ui.Shader? dotShader;

  /// The color of the ring between the frame and the dot. It is transparent
  /// unless the code is painted with an `emptyColor`.
  final Color gapColor;

  /// The shape that the eyeball (see [QrEyeballStyle.shape]) asks for, or
  /// `null` to keep the shape that goes with the eye. The ready to use
  /// painters follow it; a custom painter may ignore it.
  final QrEyeShape? dotShape;

  /// The corner radius that the eyeball (see [QrEyeballStyle.borderRadius])
  /// asks for, or `null` for the one that goes with the eye. The ready to use
  /// painters follow it; a custom painter may ignore it.
  final double? dotBorderRadius;

  final Paint? _framePaint;
  final Paint? _dotPaint;
  final Paint? _gapPaint;

  /// The square of the dot in the middle of the eye.
  Rect get dotBounds => bounds.deflate(2 * moduleSize);

  /// A paint for the frame, with its color or gradient.
  Paint get framePaint {
    final cached = _framePaint;
    if (cached != null) {
      return cached;
    }
    final paint = Paint()..color = color;
    if (shader != null) {
      paint.shader = shader;
    }
    return paint;
  }

  /// A paint for the dot in the middle, with its color or gradient.
  Paint get dotPaint {
    final cached = _dotPaint;
    if (cached != null) {
      return cached;
    }
    final paint = Paint()..color = dotColor;
    if (dotShader != null) {
      paint.shader = dotShader;
    }
    return paint;
  }

  /// A paint for the ring between the frame and the dot. It is the
  /// `emptyColor` of the code.
  Paint get gapPaint => _gapPaint ?? (Paint()..color = gapColor);
}

/// Draws the finder patterns (the three big "eyes") of a QR code.
///
/// Extend this class and pass an instance in [QrEyeStyle.painter] to draw the
/// eyes with any shape. It is called once for each of the three eyes, with
/// the canvas already positioned: draw inside [QrEyeGeometry.bounds].
///
/// Ready to use shapes: [QrEyePainter.square] and [QrEyePainter.circle].
///
/// Keep the eye readable for scanners: the frame has to be a closed dark
/// shape, around a light gap and a dark dot.
@immutable
abstract class QrEyePainter {
  /// Base constructor, so that painters can be `const`.
  const QrEyePainter();

  /// A square eye. With a [borderRadius] bigger than zero the corners are
  /// rounded (the radius is in logical pixels).
  const factory QrEyePainter.square({double borderRadius}) = QrSquareEyePainter;

  /// A circular eye.
  const factory QrEyePainter.circle() = QrCircleEyePainter;

  /// Draws one eye on the [canvas].
  void paint(Canvas canvas, QrEyeGeometry eye);
}

/// The square eye, optionally with rounded corners. See [QrEyePainter.square].
class QrSquareEyePainter extends QrEyePainter {
  /// Creates a square eye painter.
  const QrSquareEyePainter({this.borderRadius = 0})
      : assert(borderRadius >= 0, 'The border radius cannot be negative');

  /// The radius of the corners of the frame, in logical pixels.
  final double borderRadius;

  @override
  void paint(Canvas canvas, QrEyeGeometry eye) {
    final m = eye.moduleSize;
    // The corner radius of a ring that is [inset] inside the outer edge of the
    // frame, so that the frame keeps an even width when the corners are round.
    // Without rounded corners all the rings have sharp corners.
    RRect ring(double inset) => RRect.fromRectAndRadius(
          eye.bounds.deflate(inset),
          borderRadius > 0
              ? Radius.circular(math.max(0, borderRadius + m / 2 - inset))
              : Radius.zero,
        );

    canvas.drawDRRect(ring(0), ring(m), eye.framePaint);
    if (eye.gapColor.a > 0) {
      canvas.drawDRRect(ring(m), ring(2 * m), eye.gapPaint);
    }
    final dot = eye.dotBounds;
    if ((eye.dotShape ?? QrEyeShape.square) == QrEyeShape.circle) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(dot, Radius.circular(dot.width)),
        eye.dotPaint,
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          dot,
          Radius.circular(eye.dotBorderRadius ?? borderRadius / 2),
        ),
        eye.dotPaint,
      );
    }
  }

  @override
  int get hashCode => Object.hash(QrSquareEyePainter, borderRadius);

  @override
  bool operator ==(Object other) =>
      other is QrSquareEyePainter && other.borderRadius == borderRadius;
}

/// The circular eye. See [QrEyePainter.circle].
class QrCircleEyePainter extends QrEyePainter {
  /// Creates a circular eye painter.
  const QrCircleEyePainter();

  @override
  void paint(Canvas canvas, QrEyeGeometry eye) {
    final m = eye.moduleSize;
    RRect ring(double inset) {
      final rect = eye.bounds.deflate(inset);
      return RRect.fromRectAndRadius(rect, Radius.circular(rect.width / 2));
    }

    canvas.drawDRRect(ring(0), ring(m), eye.framePaint);
    if (eye.gapColor.a > 0) {
      canvas.drawDRRect(ring(m), ring(2 * m), eye.gapPaint);
    }
    if (eye.dotShape == QrEyeShape.square) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          eye.dotBounds,
          Radius.circular(eye.dotBorderRadius ?? 0),
        ),
        eye.dotPaint,
      );
    } else {
      canvas.drawRRect(ring(2 * m), eye.dotPaint);
    }
  }

  @override
  int get hashCode => (QrCircleEyePainter).hashCode;

  @override
  bool operator ==(Object other) => other is QrCircleEyePainter;
}

/// Everything a [QrDataModulePainter] needs to know to draw one module (one
/// little square) of the data of a QR code.
@immutable
class QrDataModuleGeometry {
  /// Creates the description of one module.
  const QrDataModuleGeometry({
    required this.bounds,
    required this.row,
    required this.column,
    required this.moduleCount,
    required this.isDark,
    required this.color,
    this.shader,
    required this._isDarkAt,
    this._paint,
  });

  /// The area of the module, in the coordinates of the canvas. With
  /// `gapless: true` it is a little bigger when a dark module follows, so that
  /// the modules touch without a visible seam.
  final Rect bounds;

  /// The row of the module in the code, starting at 0 at the top.
  final int row;

  /// The column of the module in the code, starting at 0 on the left.
  final int column;

  /// The number of modules in each row and column of the code.
  final int moduleCount;

  /// Whether this module is dark. It is always `true` unless the painter asks
  /// for the light ones with [QrDataModulePainter.paintsLightModules], or the
  /// code has a visible `emptyColor`: then the light modules are painted too,
  /// with [color] set to that `emptyColor`.
  final bool isDark;

  /// The color to paint with: the color of the dark modules, or the
  /// `emptyColor` of the code for a light one. When there is a [shader] the
  /// color is only the fallback, so paint with [paint].
  final Color color;

  /// The gradient of the dark modules (the one of the whole code), or `null`
  /// for a plain [color].
  final ui.Shader? shader;

  final Paint? _paint;

  /// A paint with the color or gradient to fill this module with.
  Paint get paint {
    final cached = _paint;
    if (cached != null) {
      return cached;
    }
    final result = Paint()..color = color;
    if (shader != null) {
      result.shader = shader;
    }
    return result;
  }

  final bool Function(int row, int column) _isDarkAt;

  /// Whether the module that is [rowOffset] rows and [columnOffset] columns
  /// away from this one is dark. Positions outside the code, and modules that
  /// are hidden behind an embedded image, are light. Use it to join the
  /// modules or to round only the corners that are not touching another one.
  bool isDarkAt(int rowOffset, int columnOffset) =>
      _isDarkAt(row + rowOffset, column + columnOffset);

  /// Whether the module above is dark.
  bool get isDarkTop => isDarkAt(-1, 0);

  /// Whether the module below is dark.
  bool get isDarkBottom => isDarkAt(1, 0);

  /// Whether the module on the left is dark.
  bool get isDarkLeft => isDarkAt(0, -1);

  /// Whether the module on the right is dark.
  bool get isDarkRight => isDarkAt(0, 1);
}

/// Draws the data modules of a QR code (everything except the three eyes).
///
/// Extend this class and pass an instance in [QrDataModuleStyle.painter] to
/// draw each module with any shape. It is called once for each dark module
/// (and for each light one too, if [paintsLightModules] is `true`).
///
/// Ready to use shapes: [QrDataModulePainter.square],
/// [QrDataModulePainter.circle] and [QrDataModulePainter.rounded].
///
/// Keep the modules inside [QrDataModuleGeometry.bounds], and dark enough
/// against the background: scanners need the contrast.
@immutable
abstract class QrDataModulePainter {
  /// Base constructor, so that painters can be `const`.
  const QrDataModulePainter();

  /// Square modules.
  const factory QrDataModulePainter.square() = QrSquareDataModulePainter;

  /// Circular modules.
  const factory QrDataModulePainter.circle() = QrCircleDataModulePainter;

  /// Squares with rounded corners. With [joined] (the default) a corner is
  /// only rounded when no dark module touches it, so neighbours merge into
  /// smooth blobs. The radius is in logical pixels.
  const factory QrDataModulePainter.rounded({
    required double borderRadius,
    bool joined,
  }) = QrRoundedDataModulePainter;

  /// Whether [paint] is always called for the light modules too (with
  /// [QrDataModuleGeometry.isDark] set to `false`). It is `false` unless
  /// overridden, as most shapes only paint the dark modules. Whatever this
  /// says, when the code has a visible `emptyColor` the light modules are
  /// painted with the same shape, in that color.
  bool get paintsLightModules => false;

  /// Draws one module on the [canvas].
  void paint(Canvas canvas, QrDataModuleGeometry module);
}

/// Square modules. See [QrDataModulePainter.square].
class QrSquareDataModulePainter extends QrDataModulePainter {
  /// Creates a square module painter.
  const QrSquareDataModulePainter();

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    canvas.drawRect(module.bounds, module.paint);
  }

  @override
  int get hashCode => (QrSquareDataModulePainter).hashCode;

  @override
  bool operator ==(Object other) => other is QrSquareDataModulePainter;
}

/// Circular modules. See [QrDataModulePainter.circle].
class QrCircleDataModulePainter extends QrDataModulePainter {
  /// Creates a circular module painter.
  const QrCircleDataModulePainter();

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    final rect = module.bounds;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.width / 2)),
      module.paint,
    );
  }

  @override
  int get hashCode => (QrCircleDataModulePainter).hashCode;

  @override
  bool operator ==(Object other) => other is QrCircleDataModulePainter;
}

/// Squares with rounded corners. See [QrDataModulePainter.rounded].
class QrRoundedDataModulePainter extends QrDataModulePainter {
  /// Creates a rounded module painter.
  const QrRoundedDataModulePainter({
    required this.borderRadius,
    this.joined = true,
  }) : assert(borderRadius >= 0, 'The border radius cannot be negative');

  /// The radius of the corners, in logical pixels.
  final double borderRadius;

  /// Whether corners that touch another dark module are left square, so that
  /// the modules merge.
  final bool joined;

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    final radius = Radius.circular(borderRadius);
    // A light module (painted for the emptyColor) joins the light ones.
    final dark = module.isDark;
    final top = joined && module.isDarkTop == dark;
    final bottom = joined && module.isDarkBottom == dark;
    final left = joined && module.isDarkLeft == dark;
    final right = joined && module.isDarkRight == dark;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        module.bounds,
        topLeft: top || left ? Radius.zero : radius,
        topRight: top || right ? Radius.zero : radius,
        bottomLeft: bottom || left ? Radius.zero : radius,
        bottomRight: bottom || right ? Radius.zero : radius,
      ),
      module.paint,
    );
  }

  @override
  int get hashCode => Object.hash(
        QrRoundedDataModulePainter,
        borderRadius,
        joined,
      );

  @override
  bool operator ==(Object other) =>
      other is QrRoundedDataModulePainter &&
      other.borderRadius == borderRadius &&
      other.joined == joined;
}
