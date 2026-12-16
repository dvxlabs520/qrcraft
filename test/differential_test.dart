// Compares what qrcraft renders with what the original package (qr_flutter
// 4.1.0) renders for the same inputs. The reference pictures in
// test/differential/baseline are made by tool/update_baseline.sh, with the
// same Flutter version as these tests.
//
// - Scenarios without `intentionalDifference` must be pixel identical.
// - The others must differ, and the reason is documented in the scenario. The
//   difference is limited: only a share of the pixels may differ, the middle
//   of every module must have the color it has in the original, and the pixels
//   that differ must be next to an edge (see `Scenario.grid`).
// - Every scenario must be readable by a QR decoder (the code of the original
//   package is only checked when it is not documented as broken).

@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

import 'package:qrcraft/qrcraft.dart';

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
          reason:
              'This difference is documented but did not happen: '
              '${scenario.intentionalDifference}',
        );
        expect(
          diff.sameSize ? diff.differentPixels / diff.totalPixels : 1.0,
          lessThanOrEqualTo(scenario.maxDifferentRatio),
          reason: 'Too many pixels differ from the original: $diff',
        );
        final grid = scenario.grid;
        if (grid != null) {
          _expectSameModules(scenario, grid, original, mine);
        }
      }
      if (scenario.decodable) {
        expect(decodeQr(mine), scenario.data, reason: 'qrcraft picture');
      } else if (scenario.data.runes.any((r) => r > 127)) {
        // zxing2 does not guess UTF-8: compare the bytes (see decode.dart).
        expect(
          decodeQrBytes(mine),
          utf8.encode(scenario.data),
          reason: 'qrcraft picture',
        );
      }
    });
  }
}

class _Diff {
  _Diff({
    required this.sameSize,
    required this.differentPixels,
    required this.totalPixels,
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
    return _Diff(sameSize: false, differentPixels: 0, totalPixels: 0);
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
    sameSize: true,
    differentPixels: different,
    totalPixels: a.width * a.height,
    maxChannelDifference: maxDelta,
    firstDifferences: first,
  );
}

/// Where the modules of the picture are, in pixels: the way the code is laid
/// out in `side` minus the padding. `roundModule` is the original package,
/// which rounded the size of a module to half a pixel.
class _Layout {
  _Layout(ScenarioGrid grid, this.moduleCount, {required bool roundModule}) {
    final container = grid.side - 2 * grid.padding;
    final gap = grid.gapless ? 0.0 : 0.25;
    final gaps = (moduleCount - 1) * gap;
    final size = (container - gaps) / moduleCount;
    module = roundModule ? (size * 2).roundToDouble() / 2 : size;
    final inner = module * moduleCount + gaps;
    origin = grid.padding + (container - inner) / 2;
    pitch = module + gap;
  }

  final int moduleCount;
  late final double module;
  late final double origin;
  late final double pitch;

  double left(int index) => origin + index * pitch;
}

void _expectSameModules(
  Scenario scenario,
  ScenarioGrid grid,
  Rendered original,
  Rendered mine,
) {
  final result = QrValidator.validate(
    data: scenario.data,
    version: grid.version,
    errorCorrectionLevel: grid.level,
  );
  final image = QrImage(result.qrCode!);
  final count = image.moduleCount;
  final was = _Layout(grid, count, roundModule: true);
  final now = _Layout(grid, count, roundModule: false);

  int pixel(Rendered r, double x, double y, int channel) {
    final px = x.floor(), py = y.floor();
    return r.rgba[(py * r.width + px) * 4 + channel];
  }

  bool inside(Rendered r, double x, double y) =>
      x >= 0 && y >= 0 && x < r.width && y < r.height;

  var checked = 0;
  var shift = 0.0;
  for (var row = 0; row < count; row++) {
    for (var col = 0; col < count; col++) {
      shift = math.max(
        shift,
        math.max(
          (now.left(col) - was.left(col)).abs(),
          (now.left(col) + now.module - was.left(col) - was.module).abs(),
        ),
      );
      final wasX = was.left(col) + was.module / 2;
      final wasY = was.left(row) + was.module / 2;
      final nowX = now.left(col) + now.module / 2;
      final nowY = now.left(row) + now.module / 2;
      // The original paints outside of its picture when the code is too big.
      if (!inside(original, wasX, wasY) || !inside(mine, nowX, nowY)) {
        continue;
      }
      // The middle of a module that is only a pixel or two wide is mostly the
      // anti-aliased edge of its neighbours, so its color says nothing.
      if (now.module < 3) {
        continue;
      }
      final dark = image.isDark(row, col);
      for (var c = 0; c < 4; c++) {
        final expected = !dark && scenario.lightColor != null
            ? _channels(scenario.lightColor!)[c]
            : pixel(original, wasX, wasY, c);
        expect(
          pixel(mine, nowX, nowY, c),
          expected,
          reason:
              'The middle of the module in row $row, column $col '
              '(${dark ? 'dark' : 'light'}) is not the color it should be',
        );
      }
      checked++;
    }
  }
  if (now.module >= 3) {
    expect(checked, greaterThan(count * count ~/ 2));
  }

  // The pixels that differ are next to an edge: a grid that moves by `shift`
  // pixels can only change the pixels that are less than `shift` away from
  // an edge. One more pixel is allowed for anti-aliasing.
  // Not for a scenario that paints the light modules, where the whole light
  // area is meant to change.
  final reach = shift.ceil() + 1;
  if (scenario.lightColor == null &&
      original.width == mine.width &&
      original.height == mine.height) {
    bool nearEdge(Rendered r, int x, int y) {
      final here = [
        for (var c = 0; c < 4; c++) r.rgba[(y * r.width + x) * 4 + c],
      ];
      for (var dy = -reach; dy <= reach; dy++) {
        for (var dx = -reach; dx <= reach; dx++) {
          final nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= r.width || ny >= r.height) {
            continue;
          }
          for (var c = 0; c < 4; c++) {
            if (r.rgba[(ny * r.width + nx) * 4 + c] != here[c]) {
              return true;
            }
          }
        }
      }
      return false;
    }

    final far = <String>[];
    for (var y = 0; y < mine.height; y++) {
      for (var x = 0; x < mine.width; x++) {
        final i = (y * mine.width + x) * 4;
        var differs = false;
        for (var c = 0; c < 4; c++) {
          differs |= original.rgba[i + c] != mine.rgba[i + c];
        }
        if (differs && !nearEdge(mine, x, y) && !nearEdge(original, x, y)) {
          far.add('($x, $y)');
        }
      }
    }
    expect(
      far,
      isEmpty,
      reason: 'Pixels that differ and are more than $reach pixels from an edge',
    );
  }
}

/// The red, green, blue and alpha of [color], from 0 to 255.
List<int> _channels(Color color) => [
  (color.r * 255).round(),
  (color.g * 255).round(),
  (color.b * 255).round(),
  (color.a * 255).round(),
];
