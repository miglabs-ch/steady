#!/usr/bin/env bash
# Captures the README screenshots on iOS, iPadOS and watchOS simulators, in demo mode,
# then strips every EXIF/XMP/IPTC/author tag with exiftool.
#
# Usage (macOS, Xcode and exiftool installed):
#   scripts/export-screenshots.sh <products-dir> [out-dir]
#     <products-dir>  xcodebuild's Build/Products folder, containing
#                     Debug-iphonesimulator/Steady.app and Debug-watchsimulator/SteadyWatch.app
#     [out-dir]       default: docs/screenshots
#   scripts/export-screenshots.sh --strip <dir>
#     Only strips metadata from the PNG files of <dir> (works on Linux too).
#
# The apps are launched with `-screenshots <scene>` (debug builds only, see
# Apps/iOS/App/ScreenshotMode.swift and Apps/Watch/WatchScreenshotMode.swift):
# demo data, throwaway settings, in-memory store, no real health data.
# Text is captured in English. Output names are stable and listed in docs/screenshots/README.md.
set -euo pipefail

ios_bundle="com.example.steady"
watch_bundle="com.example.steady.watchkitapp"
language=(-AppleLanguages "(en)" -AppleLocale en_US)
settle_seconds="${SETTLE_SECONDS:-6}"

die() {
  echo "✗ $*" >&2
  exit 1
}

strip_metadata() {
  local dir="$1"
  command -v exiftool >/dev/null 2>&1 || die "exiftool is required to strip metadata"
  shopt -s nullglob
  local files=("$dir"/*.png)
  ((${#files[@]})) || die "no PNG file in $dir"
  exiftool -q -overwrite_original -all= -- "${files[@]}"
  for f in "${files[@]}"; do
    meta=$(exiftool -q -q -s -G1 -EXIF:all -XMP:all -IPTC:all -Author -Artist -Creator -Copyright -OwnerName -- "$f" || true)
    [[ -z "$meta" ]] || die "metadata left in $f: $meta"
  done
  echo "✓ Metadata stripped from ${#files[@]} file(s) in $dir"
}

if [[ "${1:-}" == "--strip" ]]; then
  [[ -n "${2:-}" ]] || die "usage: $0 --strip <dir>"
  strip_metadata "$2"
  exit 0
fi

[[ "$(uname -s)" == "Darwin" ]] || die "capturing needs macOS and Xcode simulators (use --strip on other systems)"
products="${1:-}"
[[ -n "$products" ]] || die "usage: $0 <products-dir> [out-dir]"
out="${2:-docs/screenshots}"
ios_app="$products/Debug-iphonesimulator/Steady.app"
watch_app="$products/Debug-watchsimulator/SteadyWatch.app"
[[ -d "$ios_app" ]] || die "missing $ios_app (build the Steady scheme for an iOS simulator first)"
[[ -d "$watch_app" ]] || die "missing $watch_app (build the SteadyWatch scheme for a watchOS simulator first)"
mkdir -p "$out"

# Prints the UDID of the first available simulator whose name matches one of the arguments, in order,
# on the newest runtime.
find_device() {
  xcrun simctl list devices available -j | python3 -c '
import json, sys
wanted = sys.argv[1:]
data = json.load(sys.stdin)["devices"]
runtimes = sorted(data, reverse=True)
for name in wanted:
    for runtime in runtimes:
        for device in data[runtime]:
            if device["name"] == name:
                print(device["udid"])
                sys.exit(0)
sys.exit(1)
' "$@"
}

boot() {
  local udid="$1"
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null
}

clean_status_bar() {
  xcrun simctl status_bar "$1" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
}

# capture <udid> <bundle> <scene> <file>
capture() {
  local udid="$1" bundle="$2" scene="$3" file="$4"
  xcrun simctl terminate "$udid" "$bundle" 2>/dev/null || true
  xcrun simctl launch "$udid" "$bundle" -screenshots "$scene" "${language[@]}" >/dev/null
  sleep "$settle_seconds"
  xcrun simctl io "$udid" screenshot --type=png "$out/$file" >/dev/null
  [[ -s "$out/$file" ]] || die "screenshot $file is empty"
  echo "  $file"
}

# iPhone and iPad, dark and light.
shoot_ios() {
  local kind="$1" udid="$2"
  shift 2
  boot "$udid"
  clean_status_bar "$udid"
  xcrun simctl install "$udid" "$ios_app"
  for appearance in dark light; do
    xcrun simctl ui "$udid" appearance "$appearance"
    for scene in "$@"; do
      capture "$udid" "$ios_bundle" "$scene" "$kind-${scene#pad-}-$appearance.png"
    done
  done
  xcrun simctl shutdown "$udid"
}

iphone=$(find_device "iPhone 16 Pro" "iPhone 16") || die "no iPhone 16 simulator available"
ipad=$(find_device "iPad Pro 13-inch (M4)" "iPad Air 13-inch (M2)" "iPad Pro 11-inch (M4)") \
  || die "no iPad simulator available"
watch=$(find_device "Apple Watch Series 10 (46mm)" "Apple Watch Series 10 (42mm)" "Apple Watch Ultra 2 (49mm)") \
  || die "no Apple Watch simulator available"

echo "iPhone:"
shoot_ios iphone "$iphone" today checkin trends
echo "iPad:"
shoot_ios ipad "$ipad" pad-columns

# The watch has a single (dark) appearance.
echo "Apple Watch:"
boot "$watch"
xcrun simctl install "$watch" "$watch_app"
capture "$watch" "$watch_bundle" today watch-today.png
capture "$watch" "$watch_bundle" checkin watch-checkin.png
xcrun simctl shutdown "$watch"

strip_metadata "$out"
