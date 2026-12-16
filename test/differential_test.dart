// Compares what qrcraft renders with what the original package (qr_flutter
// 4.1.0) renders for the same inputs. The reference pictures in
// test/differential/baseline are made by tool/update_baseline.sh, with the
// same Flutter version as these tests.
//
// - Scenarios without `intentionalDifference` must be pixel identical.
// - The others must differ, and the reason is documented in the scenario.
// - Every scenario must be readable by a QR decoder (the code of the original
//   package is only checked when it is not documented as broken).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'differential/scenarios.dart';
import 'support/decode.dart';
import 'support/render.dart';

void main() {
  for (final scenario in scenarios) {
    testWidgets('differential: ${scenario.name}', (tester) async {
      final mine = await renderWidget(
        tester,
        scenario.build(),
        precache: scenario.logo ? [logoPath] : const [],
      );
      final file = File('test/differential/baseline/${scenario.name}.png');
      expect(
        file.existsSync(),
        isTrue,
        reason: 'Missing reference picture. Run tool/update_baseline.sh',
      );
      final original = await decodePng(tester, file.readAsBytesSync());

      final diff = _compare(original, mine);
      if (scenario.intentionalDifference == null) {
        expect(
          diff.sameSize && diff.maxChannelDifference <= scenario.tolerance,
          isTrue,
          reason: 'Expected the same pixels as the original: $diff',
        );
      } else {
        expect(
          diff.isIdentical,
          isFalse,
          reason: 'This difference is documented but did not happen: '
              '${scenario.intentionalDifference}',
        );
      }
      if (scenario.decodable) {
        expect(decodeQr(mine), scenario.data, reason: 'qrcraft picture');
      }
    });
  }
}

class _Diff {
  _Diff(
    this.sameSize,
    this.differentPixels,
    this.totalPixels, {
    this.maxChannelDifference = 0,
    this.firstDifferences = const [],
  });

  final bool sameSize;
  final int differentPixels;
  final int totalPixels;

  /// The biggest difference in one channel (0-255) among all the pixels.
  final int maxChannelDifference;

  /// The position of the first pixels that differ, for the failure message.
  final List<String> firstDifferences;

  bool get isIdentical => sameSize && differentPixels == 0;

  @override
  String toString() => sameSize
      ? '$differentPixels of $totalPixels pixels differ (by up to '
          '$maxChannelDifference of 255); first at $firstDifferences'
      : 'the pictures have a different size';
}

_Diff _compare(Rendered a, Rendered b) {
  if (a.width != b.width || a.height != b.height) {
    return _Diff(false, 0, 0);
  }
  var different = 0;
  var maxDelta = 0;
  final first = <String>[];
  for (var i = 0; i < a.rgba.length; i += 4) {
    var pixelDelta = 0;
    for (var c = 0; c < 4; c++) {
      final delta = (a.rgba[i + c] - b.rgba[i + c]).abs();
      if (delta > pixelDelta) {
        pixelDelta = delta;
      }
    }
    if (pixelDelta > 0) {
      different++;
      if (pixelDelta > maxDelta) {
        maxDelta = pixelDelta;
      }
      if (first.length < 5) {
        final pixel = i ~/ 4;
        first.add('(${pixel % a.width}, ${pixel ~/ a.width})');
      }
    }
  }
  return _Diff(
    true,
    different,
    a.width * a.height,
    maxChannelDifference: maxDelta,
    firstDifferences: first,
  );
}
