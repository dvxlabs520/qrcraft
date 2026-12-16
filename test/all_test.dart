/*
 * QR.Flutter
 * Copyright (c) 2019 the QR.Flutter authors.
 * See LICENSE for distribution and usage details.
 */
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'api_test.dart' as api;
import 'differential_test.dart' as differential;
import 'image_test.dart' as image;
import 'painter_test.dart' as painter;
import 'qr_reference_test.dart' as reference;
import 'shapes_test.dart' as shapes;

void main() {
  group('api:', api.main);
  group('differential:', differential.main);
  group('image:', image.main);
  group('painter:', painter.main);
  group('reference:', reference.main);
  group('shapes:', shapes.main);
}
