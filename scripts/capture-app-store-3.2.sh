#!/usr/bin/env bash
set -euo pipefail

# Captures the 6.9-inch Simulator screens for the Tumble 3.2 App Store cards
# into screenshots/3.2/raw. Phone screens are never edited afterwards.
#
#   scripts/capture-app-store-3.2.sh [simulator-udid]

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT/app"
OUT="$ROOT/screenshots/3.2/raw"
BUNDLE_ID="com.tumble.app"
# The "Tumble iPhone 17 Pro Max" Simulator (6.9", 1320 × 2868), found by name.
UDID="${1:-$(xcrun simctl list devices available | sed -n 's/^ *Tumble iPhone 17 Pro Max (\([0-9A-F-]*\)).*/\1/p' | head -1)}"
[ -n "$UDID" ] || { echo "Create the Simulator first: xcrun simctl create \"Tumble iPhone 17 Pro Max\" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro-Max" >&2; exit 1; }
PHOTO_LIBRARY="$ROOT/mockups-appstore-v7/photo-library"

xcrun simctl boot "$UDID" 2>/dev/null || true
# Builds into the usual DerivedData rather than a separate copy.
xcodebuild -project "$APP_DIR/Tumble.xcodeproj" -scheme Tumble -configuration Debug \
  -destination "platform=iOS Simulator,id=$UDID" build >/dev/null
PRODUCTS="$(xcodebuild -project "$APP_DIR/Tumble.xcodeproj" -scheme Tumble -configuration Debug \
  -destination "platform=iOS Simulator,id=$UDID" -showBuildSettings 2>/dev/null | awk -F' = ' '/ BUILT_PRODUCTS_DIR /{print $2; exit}')"
xcrun simctl install "$UDID" "$PRODUCTS/Tumble.app"
mkdir -p "$OUT"

container="$(xcrun simctl get_app_container "$UDID" "$BUNDLE_ID" data)"
mkdir -p "$container/Documents"
for photo in 03-flower-market 05-coastal-drive 06-rainy-crosswalk 08-sidewalk-cafe 09-beach-run 10-motel-pool 13-skateboard 14-picnic 15-concert; do
  cp "$PHOTO_LIBRARY/$photo.png" "$container/Documents/$photo.png"
done
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3

launch() {
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE_ID" "$@" >/dev/null
}

shot() {
  xcrun simctl io "$UDID" screenshot --type=png "$OUT/$1.png" >/dev/null
}

capture() {
  local name="$1"
  shift
  launch "$@"
  # Debug routes create a private draft, render the film and may present a
  # full-screen destination; capturing mid-transition gives half frames.
  sleep "${SETTLE:-10}"
  shot "$name"
}

# The loaded film is a launch-argument default, so each screen sets its own.
# Screens that show Save use free Core films, so no lock appears.
capture camera -skipOnboard -clearDraft -cameraDemo -demoImage 09-beach-run.png -tumble.filmStock sunbleached
capture film-shelf -skipOnboard -clearDraft -cameraDemo -shelfDemo -demoImage 05-coastal-drive.png -tumble.filmStock warmArchive

# -ejectHold leaves the developed print in the slot instead of opening Finish.
capture print-ejects -skipOnboard -clearDraft -cameraDemo -ejectDemo -ejectHold -demoImage 14-picnic.png -tumble.filmStock fadedInstant

capture postcard-front -skipOnboard -clearDraft -finishDemo -demoImage 08-sidewalk-cafe.png -demoStock warmArchive \
  -demoFrame classicInstant -demoNote "Wish you were here"
capture postcard-back -skipOnboard -clearDraft -finishDemo -demoImage 08-sidewalk-cafe.png -demoStock warmArchive \
  -demoFrame classicInstant -demoNote "Wish you were here" -demoBack \
  -demoBackMessage "Coffee here every morning, and nobody rushing anywhere. Same table next year?" \
  -demoPlace "Lisbon" -demoStamp airmail -demoPaper cream
capture adjust-layers -skipOnboard -clearDraft -studioDemo -demoImage 03-flower-market.png -demoStock everyday \
  -demoTopStock warmArchive -demoTopIntensity 0.7 -demoTopLayer
# The Collection seeds finished prints through the real export path first.
SETTLE=40 capture collection -skipOnboard -clearDraft -cameraDemo -drawerDemo -openCollection
capture complete -skipOnboard -clearDraft -finishDemo -completeDemo -demoImage 10-motel-pool.png -demoStock goldenHour

xcrun simctl status_bar "$UDID" clear
# Raw captures keep an alpha channel; only the rendered cards are uploaded.
