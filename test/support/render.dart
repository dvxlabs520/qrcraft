import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A picture rendered in a test: raw RGBA pixels (not premultiplied).
class Rendered {
  Rendered(this.width, this.height, this.rgba, this.png);

  final int width;
  final int height;
  final Uint8List rgba;
  final Uint8List png;
}

/// Pre-caches [files] so that `FileImage`s are ready when the widget builds.
Future<void> precacheFiles(WidgetTester tester, List<String> files) async {
  late BuildContext context;
  await tester.pumpWidget(
    Builder(
      builder: (c) {
        context = c;
        return const SizedBox();
      },
    ),
  );
  await tester.runAsync(() async {
    for (final file in files) {
      await precacheImage(FileImage(File(file)), context);
    }
  });
}

/// Renders [widget] (at a device pixel ratio of 1) and returns its pixels.
///
/// The widget is centered on a big surface and captured through a
/// [RepaintBoundary], so the result only depends on the widget itself.
Future<Rendered> renderWidget(
  WidgetTester tester,
  Widget widget, {
  List<String> precache = const [],
}) async {
  tester.view
    ..physicalSize = const Size(1400, 1400)
    ..devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (precache.isNotEmpty) {
    await precacheFiles(tester, precache);
  }
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(key: key, child: widget),
      ),
    ),
  );
  await tester.pumpAndSettle();
  late Rendered result;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    result = Rendered(
      image.width,
      image.height,
      rgba.buffer.asUint8List(),
      png.buffer.asUint8List(),
    );
    image.dispose();
  });
  return result;
}

/// Decodes a PNG file into [Rendered].
Future<Rendered> decodePng(WidgetTester tester, Uint8List png) async {
  late Rendered result;
  await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(png);
    final frame = await codec.getNextFrame();
    final rgba = (await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    result = Rendered(
      frame.image.width,
      frame.image.height,
      rgba.buffer.asUint8List(),
      png,
    );
    frame.image.dispose();
    codec.dispose();
  });
  return result;
}
