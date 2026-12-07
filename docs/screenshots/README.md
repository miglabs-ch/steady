# Screenshots

The images in this folder are shown in the main README. They are generated, not drawn by hand.

## Files

| File | Device | Screen | Appearance |
|---|---|---|---|
| `iphone-today-dark.png` | iPhone 16 Pro | Today | dark |
| `iphone-today-light.png` | iPhone 16 Pro | Today | light |
| `iphone-checkin-dark.png` | iPhone 16 Pro | Check-in sheet | dark |
| `iphone-checkin-light.png` | iPhone 16 Pro | Check-in sheet | light |
| `iphone-trends-dark.png` | iPhone 16 Pro | Trends | dark |
| `iphone-trends-light.png` | iPhone 16 Pro | Trends | light |
| `ipad-columns-dark.png` | iPad Pro 13-inch (M4) | Today and Trends in columns | dark |
| `ipad-columns-light.png` | iPad Pro 13-inch (M4) | Today and Trends in columns | light |
| `watch-today.png` | Apple Watch Series 10 (46 mm) | Today | dark (watchOS) |
| `watch-checkin.png` | Apple Watch Series 10 (46 mm) | Check-in, energy step | dark (watchOS) |

The script falls back to a close model (iPhone 16, another iPad or watch size) when the preferred
simulator is not installed. Names stay the same.

## How they are made

1. Debug builds accept a launch argument, `-screenshots <scene>` (`today`, `checkin`, `trends`,
   `pad-columns`; on the watch `today`, `checkin`). The app then starts in **demo mode** with throwaway
   settings, an in-memory store and no watch link: no real health data is read or written.
   See `Apps/iOS/App/ScreenshotMode.swift` and `Apps/Watch/WatchScreenshotMode.swift`.
   Release builds do not contain this code.
2. `scripts/export-screenshots.sh` installs the apps on simulators, sets a clean status bar (9:41, full
   battery), switches dark and light appearance with `simctl ui`, launches each scene in English and saves
   the screen with `simctl io screenshot`. It opens Simulator.app first (`OPEN_SIMULATOR=0` to skip), so the
   device has a real display session.
3. The script first checks that the iOS build contains the screenshot mode (Debug configuration).
   Each capture is checked, and the script stops with diagnostics when:
   - the app process is no longer alive after the wait (`SETTLE_SECONDS`, 6 s by default);
   - the image is the home screen (same hash as a screenshot taken with the app closed);
   - two different scenes give the same image.

   The diagnostics are: what the app wrote on stdout and stderr (a Swift runtime trap prints its
   `Fatal error: …` there), the unified log of the app process, the system log lines about the bundle,
   and the crash reports written since the start of the run (`~/Library/Logs/DiagnosticReports` and the
   simulator's own `CrashReporter` folder).
4. The same script strips every EXIF, XMP, IPTC and author tag with `exiftool -all=`, then checks that
   nothing is left. `scripts/check-anonymity.sh` refuses any image that still carries metadata.

## In CI

The `apple-macos` job runs these steps after the tests, **only on pushes to `main`**, and uploads the
images as the `screenshots` artifact (kept 30 days). The job never commits or pushes.

To update the images:

```sh
gh run list --workflow ci.yml --branch main --limit 5
gh run download <run-id> --name screenshots --dir /tmp/steady-screenshots
scripts/export-screenshots.sh --strip /tmp/steady-screenshots   # again, to be safe
cp /tmp/steady-screenshots/*.png docs/screenshots/
scripts/check-anonymity.sh
```

## Locally (macOS)

```sh
xcodegen generate
xcodebuild build -project Steady.xcodeproj -scheme Steady \
  -destination 'platform=iOS Simulator,name=iPhone 16' -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO
xcodebuild build -project Steady.xcodeproj -scheme SteadyWatch \
  -destination 'generic/platform=watchOS Simulator' -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO
scripts/export-screenshots.sh DerivedData/Build/Products docs/screenshots
```
