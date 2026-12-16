#!/usr/bin/env bash
# Renders the reference pictures of the differential test
# (test/differential/baseline/*.png) with the ORIGINAL package (qr_flutter
# 4.1.0, commit d5e7206 of this history), using the Flutter version on the PATH.
#
# Run it again whenever the Flutter version changes, then run
# `flutter test test/differential_test.dart`.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# The original package: qr_flutter 4.1.0, commit d5e7206 of this history.
base_ref="${BASE_REF:-d5e7206396105d643113618290bbcc755d05f492}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git -C "$root" archive "$base_ref" | tar -x -C "$work"
mkdir -p "$work/test/differential" "$work/test/support" "$work/test/.images"
cp "$root/test/.images/logo.png" "$work/test/.images/"
cp "$root/test/support/render.dart" "$work/test/support/"
sed "s#package:qrcraft/qrcraft.dart#package:qr_flutter/qr_flutter.dart#" \
  "$root/test/differential/scenarios.dart" > "$work/test/differential/scenarios.dart"
cp "$root/tool/baseline_render_test.dart.template" "$work/test/baseline_render_test.dart"

out="$root/test/differential/baseline"
rm -rf "$out"
mkdir -p "$out"
(
  cd "$work"
  flutter pub get >/dev/null
  QRCRAFT_BASELINE_OUT="$out" flutter test test/baseline_render_test.dart
)
flutter --version | head -1 > "$out/FLUTTER_VERSION"
echo "Reference pictures written to $out"
