/*
 * Copyright (c) 2026 DvxLabs.
 * See LICENSE for distribution and usage details.
 */

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('render the example compass', () async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(const Color(0xffffb354), BlendMode.src);
    final needle = Path()
      ..moveTo(94, 34)
      ..lineTo(75, 75)
      ..lineTo(34, 94)
      ..lineTo(53, 53)
      ..close();
    canvas.drawPath(needle, Paint()..color = const Color(0xff142d48));
    canvas.drawCircle(
      const Offset(64, 64),
      6,
      Paint()..color = const Color(0xffffffff),
    );
    final picture = recorder.endRecording();
    addTearDown(picture.dispose);
    final image = await picture.toImage(128, 128);
    addTearDown(image.dispose);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('assets/compass.png').writeAsBytes(Uint8List.sublistView(data!));
  });
}
