# steady.

Your daily form, in one number. Steady is a small SwiftUI showcase app for iPhone, iPad and Apple Watch.

> **Not a medical device.** The score is for information only. It doesn’t diagnose anything and
> doesn’t replace advice from a health professional.

## What it does
- A **form score from 0 to 100**, built from three factors read from Apple Health (read-only):
  sleep (up to 40 points), resting heart rate (up to 30) and yesterday’s steps (up to 30).
  When a factor is missing, the score is **partial** and clearly marked as such.
- A quick **energy and mood check-in** (1 to 5), stored on device with SwiftData. It is not part of the score.
- **Trends** over 7 and 30 days with Swift Charts.
- A **demo mode** with 30 days of made-up, deterministic data: no Health permission needed.
- An **Apple Watch** app and two complications (circular and rectangular).
- French and English, light and dark mode, VoiceOver and Dynamic Type.

## Project layout
```
Apps/iOS                    Universal iPhone + iPad app (SwiftUI)
Apps/Watch                  watchOS app
Extensions/WatchComplication WidgetKit complications
Packages/SteadyCore         Pure Swift domain, score engine, ports (builds on Linux)
Packages/SteadyPlatform     HealthKit, SwiftData, WatchConnectivity adapters + design system
Resources                   String catalogs (fr, en)
docs/                       Architecture, ADRs, design tokens and specs
```

## Getting started
Requirements: Xcode 16 or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
open Steady.xcodeproj
```

Core tests run anywhere Swift 6 is installed, including Linux:

```sh
cd Packages/SteadyCore && swift test
```

## Privacy
No account, no server, no analytics. Health data is only read on device and never leaves it,
except for the score summary sent from the iPhone to the paired Apple Watch.

## License
MIT. See [LICENSE](LICENSE).
