# steady.

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)

**Your daily form, in one number.** Steady is a small SwiftUI showcase app for iPhone, iPad and Apple Watch.
It turns three signals from Apple Health into a simple form score from 0 to 100, and lets you log how you feel.

> **Not a medical device.** The score is for information only. It doesn’t diagnose anything and
> doesn’t replace advice from a health professional.

The badge above shows the state of `main`; build logs and screenshot artifacts are in the **Actions** tab.

## Screenshots

All screenshots use the built-in demo mode (made-up data, no Health permission).

| Today | Check-in | Trends |
|---|---|---|
| ![Today, dark](docs/screenshots/iphone-today-dark.png) | ![Check-in, dark](docs/screenshots/iphone-checkin-dark.png) | ![Trends, dark](docs/screenshots/iphone-trends-dark.png) |
| ![Today, light](docs/screenshots/iphone-today-light.png) | ![Check-in, light](docs/screenshots/iphone-checkin-light.png) | ![Trends, light](docs/screenshots/iphone-trends-light.png) |

**iPad**: Today and Trends side by side.

![iPad, Today and Trends, dark](docs/screenshots/ipad-columns-dark.png)
![iPad, Today and Trends, light](docs/screenshots/ipad-columns-light.png)

**Apple Watch**: today’s score and the two-step check-in with the Digital Crown.

![Watch, Today](docs/screenshots/watch-today.png) ![Watch, check-in](docs/screenshots/watch-checkin.png)

How the images are produced: [docs/screenshots/README.md](docs/screenshots/README.md).

## What it does
- A **form score from 0 to 100**, built from three factors read from Apple Health (read-only):
  sleep (up to 40 points), resting heart rate against your own 14-day average (up to 30)
  and yesterday’s steps (up to 30). When a factor is missing, the score is **partial** and clearly marked.
- A quick **energy and mood check-in** (1 to 5), stored on device with SwiftData. It is not part of the score.
- **Trends** over 7 and 30 days with Swift Charts.
- A **demo mode** with 30 days of made-up, deterministic data: no Health permission needed.
- An **Apple Watch** app and two complications (circular and rectangular).
- French and English, light and dark mode, VoiceOver, Dynamic Type up to AX5, iPad keyboard shortcuts.

## Architecture

Ports and adapters: a pure Swift domain in the middle, Apple frameworks at the edges.

```mermaid
flowchart TB
    subgraph Apps["Apps (SwiftUI)"]
        iOS["Steady<br/>iPhone + iPad"]
        Watch["SteadyWatch"]
        Comp["SteadyComplication<br/>WidgetKit"]
    end
    subgraph Platform["SteadyPlatform (adapters)"]
        HK["HealthKitSource<br/>read-only"]
        SD["SwiftDataCheckInStore"]
        WS["WatchSync<br/>WatchConnectivity"]
        SS["SharedSnapshotStore<br/>app group"]
        Design["SteadyDesign<br/>tokens, ring, views"]
    end
    subgraph Core["SteadyCore (pure Swift, builds on Linux)"]
        Ports["Ports<br/>HealthDataSource, CheckInStore"]
        Engine["ScoreEngine<br/>pure function"]
        Domain["DailyMetrics, CheckIn,<br/>ReadinessScore, Dashboard"]
        Demo["DemoHealthDataSource<br/>InMemoryCheckInStore"]
    end
    iOS --> HK & SD & WS & Design
    Watch --> WS & SS & Design
    Comp --> SS & Design
    HK -. implements .-> Ports
    SD -. implements .-> Ports
    Demo -. implements .-> Ports
    iOS --> Engine
    Engine --> Domain
```

Dependencies point inwards: Apps → Platform → Core. More in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
and the decision records:
[ports and adapters](docs/adr/0001-ports-adapters.md),
[XcodeGen](docs/adr/0002-xcodegen.md),
[score formula](docs/adr/0003-score-formula.md).

## Project layout
```
Apps/iOS                     Universal iPhone + iPad app (SwiftUI)
Apps/Watch                   watchOS app
Extensions/WatchComplication WidgetKit complications
Packages/SteadyCore          Pure Swift domain, score engine, ports (builds on Linux)
Packages/SteadyPlatform      HealthKit, SwiftData, WatchConnectivity adapters + design system
Resources                    String catalogs (fr, en)
docs/                        Architecture, ADRs, design tokens and specs, screenshots
scripts/                     Anonymity check, screenshot export
```

## Build

Requirements:
- Xcode 16 or later (CI uses Xcode 16.4 on macOS 15), Swift 6 with strict concurrency
- iOS / iPadOS 17 or later, watchOS 10 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): the Xcode project is generated, not versioned

```sh
brew install xcodegen
xcodegen generate
open Steady.xcodeproj
```

Pick the `Steady` scheme for iPhone and iPad, or `SteadyWatch` for the watch. No signing settings are
committed: choose your own team in Xcode to run on a device. On first launch, choose **Continue in demo mode**
to explore without Health data.

Tests:

```sh
# Core domain and score engine: anywhere Swift 6 runs, Linux included
cd Packages/SteadyCore && swift test

# App tests on the iOS simulator
xcodebuild test -project Steady.xcodeproj -scheme Steady \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

CI (`.github/workflows/ci.yml`): Core tests on Linux and an anonymity/secrets check on every push and pull
request; the Apple build, tests and screenshots run on macOS for pushes to `main`, manual runs, or the
`macos` label on a pull request.

## Privacy
No account, no server, no analytics. Health data is only read on device and never leaves it,
except for the score summary sent from the iPhone to the paired Apple Watch.

## License
MIT. See [LICENSE](LICENSE).
