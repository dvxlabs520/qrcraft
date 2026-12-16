// Copied by `tool/update_baseline.sh` into a checkout of the original package
// to render the reference pictures of the differential test.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'differential/scenarios.dart';
import 'support/render.dart';

void main() {
  final out = Directory(Platform.environment['QRCRAFT_BASELINE_OUT']!)
    ..createSync(recursive: true);
  for (final scenario in scenarios) {
    testWidgets('render ${scenario.name}', (tester) async {
      final rendered = await renderWidget(
        tester,
        scenario.build(),
        precache: scenario.logo ? [logoPath] : const [],
      );
      File('${out.path}/${scenario.name}.png').writeAsBytesSync(rendered.png);
    });
  }
}
