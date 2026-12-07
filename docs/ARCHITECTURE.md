# Architecture

Steady follows a **ports and adapters** (hexagonal) layout. The domain is pure Swift and knows nothing about
HealthKit, SwiftData or SwiftUI. Apple frameworks live at the edges, behind small protocols.

```mermaid
flowchart TB
    subgraph Apps["Apps (SwiftUI)"]
        iOS["Steady (iPhone + iPad)"]
        Watch["SteadyWatch"]
        Comp["SteadyComplication"]
    end
    subgraph Platform["SteadyPlatform"]
        HK["HealthKitSource"]
        SD["SwiftDataCheckInStore"]
        WS["WatchSync"]
        SS["SharedSnapshotStore"]
        Design["SteadyDesign"]
    end
    subgraph Core["SteadyCore (Foundation only)"]
        Ports["Ports: HealthDataSource, CheckInStore"]
        Engine["ScoreEngine, SleepMath, TrendMath"]
        Domain["DailyMetrics, CheckIn, Factor,<br/>ReadinessScore, Dashboard, WatchPayload"]
        Fakes["DemoHealthDataSource, InMemoryCheckInStore"]
    end
    Apps -- "compose + inject" --> Platform
    Apps --> Core
    Platform -- "implements ports" --> Core
```

## Modules
| Module | Depends on | Platforms | Notes |
|---|---|---|---|
| `SteadyCore` | Foundation | iOS, watchOS, macOS, Linux | Tested with Swift Testing in CI on Linux. |
| `SteadyPlatform` | SteadyCore, HealthKit, SwiftData, WatchConnectivity, WidgetKit | iOS, watchOS | Adapters only, no business rule. |
| `SteadyDesign` | SteadyCore, SwiftUI | iOS, watchOS | Colours, fonts, spacing, `SteadyRing`. |
| `Steady` (app) | all | iOS 17 / iPadOS 17 | `TabView` on compact width, `NavigationSplitView` on regular width. |
| `SteadyWatch` | all | watchOS 10 | Receives the score from the iPhone, sends check-ins back. |
| `SteadyComplication` | all | watchOS 10 | Reads the last snapshot from the shared app group. |

## Ports
- `HealthDataSource`: `requestAuthorization()` and `dailyMetrics(endingOn:days:calendar:)`.
  Adapters: `HealthKitSource` (read-only) and `DemoHealthDataSource` (30 days, fixed seed).
- `CheckInStore` (`@MainActor`): read, save (one check-in per day), delete all.
  Adapters: `SwiftDataCheckInStore` and `InMemoryCheckInStore` (tests, previews).

## Data flow
1. The app model asks the selected `HealthDataSource` for the last 30 days of `DailyMetrics`.
2. `ScoreEngine` turns them into a `ReadinessScore` per day (pure function, no I/O).
3. The iPhone sends a `WatchPayload` (today’s score + check-in) to the watch with WatchConnectivity.
4. The watch stores it in the app group; the complication timeline reads it from there.
5. Check-ins made on the watch travel back to the iPhone and are saved with SwiftData.

## Score rules
See [ADR 0003](adr/0003-score-formula.md) and `docs/design/SPECS.md` § 1. Sleep 40, resting heart rate 30, steps 30. Each factor is rounded;
the score is their sum. If a factor is missing, the score is rescaled on the available factors and marked
**partial**; the displayed contributions are rescaled too, so they always add up to the score.

## Composition and state
- Each app has one **composition root** (`SteadyApp`, `SteadyWatchApp`). It is the only place where
  adapters are created; everything else receives them through initialisers or the SwiftUI environment.
- UI state lives in `@MainActor @Observable` models: `AppModel` (iPhone and iPad) and `WatchModel`.
  Views read them from the environment. There is no singleton and no global mutable state.
- Swift 6 language mode with complete strict concurrency. WatchConnectivity callbacks arrive on a
  background queue; `WatchSync` extracts `Sendable` data and hops to the main actor.
- iPhone uses a `TabView`. iPad uses a `NavigationSplitView`; when the detail column is at least 760 pt
  wide, Today and Trends sit side by side.

## Demo and screenshot modes
- **Demo mode** is a user setting: `AppModel` reads `DemoHealthDataSource` instead of `HealthKitSource`.
  Same seed, same values, whatever the date. Sample check-ins fill past days only.
- **Screenshot mode** is a debug-only launch argument, `-screenshots <scene>`. It builds the same models
  with demo data, throwaway settings, an in-memory store and no watch link, and opens a given screen.
  `scripts/export-screenshots.sh` drives it on simulators; see [screenshots](screenshots/README.md).

## Testing and CI
| Job | Runner | When | What |
|---|---|---|---|
| `core-linux` | Ubuntu, Swift 6.2 container | every push and pull request | `swift test` on `SteadyCore` |
| `anonymity` | Ubuntu | every push and pull request | `scripts/check-anonymity.sh`: identities, UTC dates, e-mails, identifiers, signing, paths, image metadata, gitleaks |
| `apple-macos` | macOS 15, Xcode 16.4 | pushes to `main`, manual runs, `macos` label on a pull request | XcodeGen, iOS tests, watchOS build and bundle check; on pushes to `main` only, screenshots uploaded as an artifact |

Actions are pinned by commit SHA, downloaded tools by checksum, and the workflow token is read-only.

## Decisions
- [ADR 0001: ports and adapters](adr/0001-ports-adapters.md)
- [ADR 0002: XcodeGen](adr/0002-xcodegen.md)
- [ADR 0003: score formula](adr/0003-score-formula.md)
