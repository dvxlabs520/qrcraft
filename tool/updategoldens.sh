#!/usr/bin/env bash
# Regenerates the golden pictures of the widget tests (test/.golden).
# The pictures that compare qrcraft with the original package are made by
# tool/update_baseline.sh instead.
set -e
cd "$(dirname "$0")/.."
flutter test --update-goldens test/image_test.dart test/painter_test.dart test/shapes_test.dart
