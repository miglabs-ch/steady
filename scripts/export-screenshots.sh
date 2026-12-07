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

# The screenshot mode only exists in debug builds (#if DEBUG). Check that the iOS build has it, so that a
# release-like build fails here with a clear message instead of starting on onboarding or real data.
# Xcode 16 debug builds keep the code in <executable>.debug.dylib, next to a small launcher.
has_screenshot_mode() {
  local app="$1" executable binary
  executable=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$app/Info.plist")
  for binary in "$app/$executable" "$app/$executable.debug.dylib"; do
    [[ -f "$binary" ]] && grep -a -q "ScreenshotScene" "$binary" && return 0
  done
  return 1
}
has_screenshot_mode "$ios_app" \
  || die "$ios_app has no screenshot mode: build the Debug configuration (xcodebuild test/build default)"
mkdir -p "$out"

# Every failure ends in die(): no PNG left in a "success" that only shows the home screen.
diag=$(mktemp -d "${TMPDIR:-/tmp}/steady-screenshots-diag.XXXXXX")
started_at=$(mktemp "$diag/started.XXXXXX") # reference time for crash reports
hashes="$diag/hashes.txt"
: >"$hashes"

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

# Simulator.app gives the device a real display session; without it, an iOS app launched by
# `simctl launch` can stay in the background while SpringBoard keeps the screen.
# Set OPEN_SIMULATOR=0 to skip it.
open_simulator() {
  [[ "${OPEN_SIMULATOR:-1}" == "1" ]] || return 0
  open -a Simulator --args -CurrentDeviceUDID "$1" || echo "  (could not open Simulator.app, going on headless)"
}

boot() {
  local udid="$1"
  xcrun simctl boot "$udid" 2>/dev/null || true
  open_simulator "$udid"
  xcrun simctl bootstatus "$udid" -b >/dev/null
}

clean_status_bar() {
  xcrun simctl status_bar "$1" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
}

executable_of() {
  /usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$1/Info.plist"
}

file_hash() {
  shasum -a 256 "$1" | cut -d ' ' -f 1
}

# Prints what helps to understand why an app is not on screen: what the app wrote on stdout/stderr
# (a Swift runtime trap prints its "Fatal error: …" message there, not in the unified log), the unified
# log of the process itself, the system lines about the bundle, and crash reports, wherever they land.
# dump_diagnostics <udid> <bundle> <executable> [pid] [output-prefix]
dump_diagnostics() {
  local udid="$1" bundle="$2" executable="$3" pid="${4:-}" output="${5:-}"
  {
    if [[ -n "$output" ]]; then
      local stream
      for stream in stderr stdout; do
        echo "---- app $stream ($executable) ----"
        if [[ -s "$output.$stream" ]]; then tail -n 120 "$output.$stream"; else echo "(empty)"; fi
      done
    fi
    if [[ -n "$pid" ]]; then
      echo "---- simulator log of the process itself (pid $pid, last 2 minutes, info and debug included) ----"
      xcrun simctl spawn "$udid" log show --last 2m --style compact --info --debug \
        --predicate "processIdentifier == $pid" 2>&1 | tail -n 200 || true
    fi
    echo "---- simulator log about the bundle (last 2 minutes, $executable / $bundle) ----"
    xcrun simctl spawn "$udid" log show --last 2m --style compact \
      --predicate "process == \"$executable\" OR eventMessage CONTAINS \"$bundle\"" 2>&1 | tail -n 80 || true
    echo "---- crash reports since the start of this run ----"
    # ReportCrash writes the report a few seconds after the process died: look several times.
    local found=0 report tries=0
    local places=("$HOME/Library/Logs/DiagnosticReports" "/Library/Logs/DiagnosticReports"
      "$HOME/Library/Developer/CoreSimulator/Devices/$udid/data/Library/Logs/CrashReporter")
    while ((found == 0 && tries < 5)); do
      while IFS= read -r report; do
        found=1
        echo "== $report"
        head -n 120 "$report"
      done < <(find "${places[@]}" -newer "$started_at" -type f \( -name "*.ips" -o -name "*.crash" \) \
        -exec grep -l -e "$executable" -e "$bundle" {} + 2>/dev/null || true)
      ((found)) || { tries=$((tries + 1)); sleep 2; }
    done
    ((found)) || echo "(none in: ${places[*]})"
    echo "----"
  } >&2
}

# Hash of what the device shows without the app (home screen), once two screenshots in a row agree,
# so that the closing animation is over. The status bar is frozen at 9:41, so it is stable on iOS.
home_screen_hash() {
  local udid="$1" previous="" current tries=0
  while ((tries < 10)); do
    sleep 1
    xcrun simctl io "$udid" screenshot --type=png "$diag/home.png" >/dev/null 2>&1
    current=$(file_hash "$diag/home.png")
    [[ "$current" == "$previous" ]] && break
    previous="$current"
    tries=$((tries + 1))
  done
  echo "$current"
}

# capture <udid> <bundle> <executable> <scene> <file>
capture() {
  local udid="$1" bundle="$2" executable="$3" scene="$4" file="$5"
  local launched pid="" home_hash shot_hash previous

  xcrun simctl terminate "$udid" "$bundle" 2>/dev/null || true
  home_hash=$(home_screen_hash "$udid")

  # The app's stdout and stderr go to host files (simulator apps are host processes), so that a
  # "Fatal error: …" message is not lost.
  local output="$diag/${file%.png}"
  if ! launched=$(xcrun simctl launch --terminate-running-process \
    --stdout="$output.stdout" --stderr="$output.stderr" "$udid" "$bundle" \
    -screenshots "$scene" "${language[@]}" 2>&1); then
    echo "$launched" >&2
    dump_diagnostics "$udid" "$bundle" "$executable" "" "$output"
    die "could not launch $bundle for $file"
  fi
  echo "    launch: $launched"
  pid="${launched##*: }"
  [[ "$pid" =~ ^[0-9]+$ ]] || die "no process id in the launch output for $file: $launched"

  sleep "$settle_seconds"

  # Simulator apps are host processes: the pid must still be alive after the wait.
  if ! kill -0 "$pid" 2>/dev/null; then
    dump_diagnostics "$udid" "$bundle" "$executable" "$pid" "$output"
    die "$executable (pid $pid) is no longer running after ${settle_seconds}s, scene $scene ($file)"
  fi

  xcrun simctl io "$udid" screenshot --type=png "$out/$file" >/dev/null
  [[ -s "$out/$file" ]] || die "screenshot $file is empty"

  shot_hash=$(file_hash "$out/$file")
  if [[ "$shot_hash" == "$home_hash" ]]; then
    dump_diagnostics "$udid" "$bundle" "$executable" "$pid" "$output"
    die "$file shows the home screen, not the app (process $pid alive but not in front)"
  fi
  previous=$(grep -F "$shot_hash " "$hashes" | cut -d ' ' -f 2 || true)
  if [[ -n "$previous" ]]; then
    dump_diagnostics "$udid" "$bundle" "$executable" "$pid" "$output"
    die "$file is identical to $previous: two different scenes gave the same image"
  fi
  echo "$shot_hash $file" >>"$hashes"
  echo "  $file"
}

# iPhone and iPad, dark and light.
shoot_ios() {
  local kind="$1" udid="$2" executable
  shift 2
  executable=$(executable_of "$ios_app")
  boot "$udid"
  clean_status_bar "$udid"
  xcrun simctl install "$udid" "$ios_app"
  for appearance in dark light; do
    xcrun simctl ui "$udid" appearance "$appearance"
    for scene in "$@"; do
      capture "$udid" "$ios_bundle" "$executable" "$scene" "$kind-${scene#pad-}-$appearance.png"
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
watch_executable=$(executable_of "$watch_app")
capture "$watch" "$watch_bundle" "$watch_executable" today watch-today.png
capture "$watch" "$watch_bundle" "$watch_executable" checkin watch-checkin.png
xcrun simctl shutdown "$watch"

strip_metadata "$out"
rm -rf "$diag"
