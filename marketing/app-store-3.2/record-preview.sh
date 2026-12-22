#!/usr/bin/env bash
set -euo pipefail

# Records the Tumble 3.2 App Preview (iPhone 6.9", 886 × 1920, under 30 s) from the
# real app on the 6.9-inch Simulator and adds an original sound bed: shutter,
# print motor, card flips and taps, synthesised with ffmpeg (no music, so no
# licence is needed). Run scripts/capture-app-store-3.2.sh first: it builds
# and installs the app. The photo is a group of friends with a birthday cake,
# chosen so nothing in the preview is borderline for App Review.
#
#   marketing/app-store-3.2/record-preview.sh [simulator-udid]

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# The "Tumble iPhone 17 Pro Max" Simulator (6.9", 1320 × 2868), found by name.
U="${1:-$(xcrun simctl list devices available | sed -n 's/^ *Tumble iPhone 17 Pro Max (\([0-9A-F-]*\)).*/\1/p' | head -1)}"
[ -n "$U" ] || { echo "Create the Simulator first: xcrun simctl create \"Tumble iPhone 17 Pro Max\" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro-Max" >&2; exit 1; }
OUT="$ROOT/screenshots/3.2/preview"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
now() { perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }
# Every tap is logged as "<sound> <seconds since recording began>", and the
# sound bed is laid out from that log, so it stays in sync however long the
# Simulator takes over each tap.
mark() { echo "$1 $(echo "$(now) - $T0" | bc)" >> "$WORK/marks"; }
T() { mark "${2:-tap}"; axe tap --label "$1" --udid "$U" >/dev/null 2>&1 || echo "missed: $1"; }
I() { mark "${2:-tap}"; axe tap --id "$1" --udid "$U" >/dev/null 2>&1 || echo "missed: $1"; }
XY() { mark "${3:-tap}"; axe tap -x "$1" -y "$2" --udid "$U" >/dev/null; }

xcrun simctl privacy "$U" grant photos-add com.tumble.app
xcrun simctl terminate "$U" com.tumble.app 2>/dev/null || true
PHOTO=07-rooftop-birthday.png
DATA="$(xcrun simctl get_app_container "$U" com.tumble.app data)"
mkdir -p "$DATA/Documents"
cp "$ROOT/mockups-appstore-v7/photo-library/$PHOTO" "$DATA/Documents/$PHOTO"
# Start on Faded Instant so loading Sunbleached on camera visibly changes it.
# It is written as a normal preference, by the container's path (a bare
# "com.tumble.app" domain is not the app's own file), because a launch
# argument would pin the film and the shelf could not change it.
xcrun simctl spawn "$U" defaults write "$DATA/Library/Preferences/com.tumble.app" tumble.filmStock fadedInstant
xcrun simctl status_bar "$U" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
xcrun simctl launch "$U" com.tumble.app -skipOnboard -clearDraft -cameraDemo -demoImage "$PHOTO" >/dev/null
sleep 5

xcrun simctl io "$U" recordVideo --codec=h264 --force "$WORK/take.mp4" >/dev/null 2>&1 &
REC=$!
T0="$(now)"
sleep 1.2
I camera.film; sleep 2.1
XY 215 375; sleep 1.4                   # Sunbleached on the shelf
T "Take photo" shutter; sleep 4.9
T "Postcard"; sleep 1.2
I "Turn postcard over" flip; sleep 1.3
XY 231 791; sleep 1.0                   # Sunset stamp
I "Turn postcard over" flip; sleep 1.2
T "Adjust"; sleep 1.1
T "Add a film on top"; sleep 0.8
T "Core"; sleep 0.2
T "Warm Archive. A photo that sat in a shoebox."; sleep 1.3
T "Done"; sleep 1.6
T "Save"; sleep 3.0
kill -INT "$REC"; wait "$REC" 2>/dev/null || true
xcrun simctl status_bar "$U" clear

sfx() { ffmpeg -v error -y -f lavfi -i "$2" -af "$3" -ar 48000 -ac 2 "$WORK/$1.wav"; }
sfx click "anoisesrc=d=0.06:c=white:a=0.9" "highpass=f=1800,afade=t=out:st=0.005:d=0.055,volume=0.9"
sfx motor "anoisesrc=d=1.1:c=brown:a=0.8" "lowpass=f=900,tremolo=f=14:d=0.7,afade=t=in:d=0.08,afade=t=out:st=0.9:d=0.2,volume=0.55"
sfx flip "anoisesrc=d=0.22:c=pink:a=0.8" "bandpass=f=2500:w=1800,afade=t=in:d=0.04,afade=t=out:st=0.08:d=0.14,volume=0.5"
sfx tap "anoisesrc=d=0.025:c=white:a=0.5" "bandpass=f=3500:w=2000,afade=t=out:st=0.004:d=0.02,volume=0.25"

LEN="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/take.mp4")"
LEN="$(python3 -c "print(min(float('$LEN'), 29.9))")"
python3 - "$WORK" "$LEN" <<'PY'
import subprocess, sys
work, length = sys.argv[1], sys.argv[2]
# Measured on the 6.9-inch Simulator: the screen reacts ~0.35 s after a tap
# is sent; the print starts sliding out ~0.3 s after the shutter.
events = []
for line in open(f"{work}/marks"):
    kind, t = line.split()
    t = float(t) + 0.35
    if kind == "shutter":
        events += [("click", t), ("motor", t + 0.3)]
    else:
        events.append((kind, t))
inputs, filters = [], []
for i, (name, t) in enumerate(events):
    inputs += ["-i", f"{work}/{name}.wav"]
    ms = max(0, int(t * 1000))
    filters.append(f"[{i + 1}:a]adelay={ms}|{ms}[e{i}]")
mix = "[0:a]" + "".join(f"[e{i}]" for i in range(len(events))) + f"amix=inputs={len(events) + 1}:normalize=0,alimiter=limit=0.8[a]"
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-t", length, "-i", "anullsrc=r=48000:cl=stereo"] + inputs +
               ["-filter_complex", ";".join(filters + [mix]), "-map", "[a]", "-t", length, "-c:a", "pcm_s16le", f"{work}/bed.wav"],
               check=True)
PY

# 1320 × 2868 → 886 × 1925, trimmed to Apple's 886 × 1920.
ffmpeg -v error -y -i "$WORK/take.mp4" -i "$WORK/bed.wav" \
  -vf "scale=886:1925:flags=lanczos,crop=886:1920:0:0,fps=30,format=yuv420p" \
  -c:v libx264 -profile:v high -crf 18 -preset slow -c:a aac -b:a 256k -ar 48000 -t "$LEN" -movflags +faststart \
  "$OUT/tumble-3.2-preview-6.9.mp4"
rm -rf "$WORK"
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate:format=duration -of compact "$OUT/tumble-3.2-preview-6.9.mp4"
