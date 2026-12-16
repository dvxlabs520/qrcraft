/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */

import 'package:qr/qr.dart' as qr4;

/// The QR code error correction levels, as integer constants.
///
/// `package:qr` 4.x replaced this class with an enum. qrcraft keeps the
/// integer API of `package:qr` 3.x (and therefore of `qr_flutter`) so that
/// existing code keeps compiling unchanged. The values are the same ones that
/// `package:qr` 3.x used.
// ignore: avoid_classes_with_only_static_members
class QrErrorCorrectLevel {
  /// Level L (Low): about 7% of the data can be restored.
  static const int L = 1;

  /// Level M (Medium): about 15% of the data can be restored.
  static const int M = 0;

  /// Level Q (Quartile): about 25% of the data can be restored.
  static const int Q = 3;

  /// Level H (High): about 30% of the data can be restored.
  static const int H = 2;

  /// All the levels, from the lowest to the highest error correction.
  static const List<int> levels = [L, M, Q, H];

  /// Returns a human readable name for [level].
  static String getName(int level) => switch (level) {
    L => 'Low',
    M => 'Medium',
    Q => 'Quartile',
    H => 'High',
    _ => throw ArgumentError('level $level not supported'),
  };
}

/// Converts an integer level to the `package:qr` 4.x enum.
///
/// The index of each `package:qr` enum value is the same as the integer value
/// that `package:qr` 3.x used, so this is a plain lookup.
qr4.QrErrorCorrectLevel toQr4Level(int level) {
  RangeError.checkValidIndex(
    level,
    QrErrorCorrectLevel.levels,
    'errorCorrectLevel',
  );
  return qr4.QrErrorCorrectLevel.values[level];
}

/// Converts a `package:qr` 4.x enum value to the integer level.
int fromQr4Level(qr4.QrErrorCorrectLevel level) => level.index;
