/*
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:qrcraft/qrcraft.dart';

/// The same destination makes it easy to compare styles.
const destination = 'https://flutter.dev';

/// The gallery and the README use the same QR configurations.
enum Sample {
  /// A single gradient across joined modules and eye frames.
  gradient('Gradient', 'Joined corners and a navy to teal gradient.'),

  /// Different colors for the frame, dot and light cells.
  dots('Dots', 'Round modules, tinted gaps and plum centers.'),

  /// A clipped image, also included in the exported PNG.
  logo('Logo', 'A circular image with clear space around it.'),

  /// A live widget centered over the code.
  widget('Widget', 'A live badge. Use an image to include it in a PNG.'),

  /// A custom shape drawn on the canvas.
  custom('Custom', 'A painter rounds two corners of each module.'),

  /// A QR code made from the UTF-8 bytes of the URL.
  bytes('Bytes', 'The same link encoded from a list of bytes.');

  const Sample(this.label, this.description);

  /// Short name for the style selector.
  final String label;

  /// Explains the selected style.
  final String description;

  /// Builds a square view with room for at least four light modules per side.
  QrImageView view(String text, double side) {
    const paper = Color(0xffffffff);
    const ink = Color(0xff142d48);
    const plum = Color(0xff802254);
    const level = QrErrorCorrectLevel.H;
    final padding = EdgeInsets.all(side * 6 / 41);
    final label = 'QR code for $text';

    if (this == bytes) {
      return QrImageView.fromBytes(
        data: utf8.encode(text),
        size: side,
        padding: padding,
        backgroundColor: paper,
        errorCorrectionLevel: level,
        semanticsLabel: label,
      );
    }

    return QrImageView(
      data: text,
      size: side,
      padding: padding,
      backgroundColor: paper,
      errorCorrectionLevel: level,
      semanticsLabel: label,
      gradient: this == gradient
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [ink, Color(0xff007161)],
            )
          : null,
      eyeStyle: QrEyeStyle(
        color: ink,
        painter: QrEyePainter.square(borderRadius: side * 0.028),
        eyeballStyle: this == dots
            ? const QrEyeballStyle(color: plum, shape: QrEyeShape.circle)
            : null,
      ),
      emptyColor: this == dots ? const Color(0xfff6edf5) : null,
      dataModuleStyle: QrDataModuleStyle(
        color: this == dots ? plum : ink,
        painter: switch (this) {
          Sample.gradient => QrDataModulePainter.rounded(
            borderRadius: side * 0.012,
          ),
          Sample.dots => const QrDataModulePainter.circle(),
          Sample.custom => const _LeafPainter(),
          _ => const QrDataModulePainter.square(),
        },
      ),
      embeddedImage: this == logo
          ? const AssetImage('assets/compass.png')
          : null,
      embeddedWidget: this == widget
          ? const ExcludeSemantics(
              child: ColoredBox(
                color: ink,
                child: Center(
                  child: Text(
                    'Q',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      color: paper,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            )
          : null,
      embeddedImageStyle: QrEmbeddedImageStyle(
        size: Size.square(side * 0.12),
        safeArea: true,
        safeAreaPadding: EdgeInsets.all(side * 0.012),
        clipShape: EmbeddedImageShape.circle,
      ),
    );
  }
}

class _LeafPainter extends QrDataModulePainter {
  const _LeafPainter();

  @override
  void paint(Canvas canvas, QrDataModuleGeometry module) {
    final radius = Radius.circular(module.bounds.shortestSide * 0.44);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        module.bounds,
        topLeft: radius,
        bottomRight: radius,
      ),
      module.paint,
    );
  }
}
