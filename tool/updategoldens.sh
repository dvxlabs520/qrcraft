#!/usr/bin/env bash
# Regenerates the golden pictures of the widget tests (test/.golden).
# The pictures that compare qrcraft with the original package are made by
# tool/update_baseline.sh instead.
set -e
cd "$(dirname "$0")/.."
flutter test --update-goldens \
  test/image_test.dart test/painter_test.dart test/shapes_test.dart \
  test/combined_test.dart test/padding_test.dart test/empty_color_test.dart \
  test/embedded_logo_cutout_test.dart test/embedded_logo_clip_test.dart \
  test/gradient_test.dart test/eyeball_style_test.dart \
  test/embedded_widget_test.dart test/exporter_test.dart
