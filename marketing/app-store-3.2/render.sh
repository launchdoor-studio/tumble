#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

# Compiled with the app's grade pipeline so every graded photograph outside
# the phone is exactly what Tumble produces. Pass a page prefix (e.g. 03) to
# render one card.
bin="$(mktemp -d)/render-screenshots-3.2"
swiftc -O -parse-as-library marketing/app-store-3.2/render.swift \
  scripts/film-grade.swift app/TumbleKit/Filter/FilmStock.swift -o "$bin"
"$bin" "$@"
rm -f "$bin"

# 6.1- and 6.3-inch iPhones share the 6.9-inch aspect ratio: an exact resample.
rm -rf screenshots/3.2/final-63
mkdir -p screenshots/3.2/final-63
for page in screenshots/3.2/final/*.png; do
  sips -z 2622 1206 "$page" --out "screenshots/3.2/final-63/$(basename "$page")" >/dev/null
done

asc screenshots validate --path screenshots/3.2/final --device-type APP_IPHONE_67 --output table
asc screenshots validate --path screenshots/3.2/final-63 --device-type APP_IPHONE_61 --output table
