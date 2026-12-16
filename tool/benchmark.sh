#!/usr/bin/env bash
# Measures how long it takes to make and to paint QR codes, with qrcraft and
# with the original package (qr_flutter 4.1.0, commit d5e7206 of this history), by
# running the same code (tool/benchmark_test.dart.template) on both.
#
# Usage: tool/benchmark.sh [rounds]     (default: 3 rounds each)
#
# It runs in `flutter test`, so Dart is in JIT mode with assertions on: the
# absolute times are slower than in a release app. Compare the two columns, not
# the numbers with those of a phone. The results depend on the machine.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# The original package: qr_flutter 4.1.0, commit d5e7206 of this history.
base_ref="${BASE_REF:-d5e7206396105d643113618290bbcc755d05f492}"
rounds="${1:-3}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/original" "$work/qrcraft"
git -C "$root" archive "$base_ref" | tar -x -C "$work/original"
git -C "$root" archive HEAD | tar -x -C "$work/qrcraft"
for entry in "original:qr_flutter" "qrcraft:qrcraft"; do
  dir="$work/${entry%%:*}"
  package="${entry##*:}"
  sed "s/PACKAGE/$package/g" "$root/tool/benchmark_test.dart.template" \
    > "$dir/test/benchmark_test.dart"
  (cd "$dir" && flutter pub get >/dev/null)
done

echo "# $(flutter --version | head -1)"
echo "# $(uname -sm), $(sysctl -n machdep.cpu.brand_string 2>/dev/null || true)"
echo "# rounds: $rounds (median of the iterations, in microseconds)"
for round in $(seq 1 "$rounds"); do
  for side in original qrcraft; do
    (cd "$work/$side" && flutter test test/benchmark_test.dart 2>&1 \
      | grep '^BENCH' | sed "s/^BENCH,/$side,$round,/")
  done
done | sort -t, -k3,3 -k1,1 -k2,2n | awk -F, '
  { key=$3; side=$1; v[key,side]=v[key,side] " " $4; keys[key]=1 }
  END {
    for (k in keys) printf "%-32s %-26s %-26s\n", k, v[k,"original"], v[k,"qrcraft"]
  }' | sort | { printf "%-32s %-26s %-26s\n" measurement "qr_flutter 4.1.0 (us)" "qrcraft (us)"; cat; }
