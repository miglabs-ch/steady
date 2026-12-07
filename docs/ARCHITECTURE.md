# Architecture

Steady follows a **ports and adapters** (hexagonal) layout. The domain is pure Swift and knows nothing about
HealthKit, SwiftData or SwiftUI. Apple frameworks live at the edges, behind small protocols.

```
            ┌──────────────── Apps (SwiftUI) ────────────────┐
            │  Apps/iOS     Apps/Watch     WatchComplication │
            └───────────────┬────────────────────────────────┘
                            │ compose + inject
            ┌───────────────▼──────────── SteadyPlatform ────┐
            │ HealthKitSource      SwiftDataCheckInStore     │   adapters
            │ WatchSync            SharedSnapshotStore       │
            │ SteadyDesign (tokens, SteadyRing, shared views)│
            └───────────────┬────────────────────────────────┘
                            │ implements
            ┌───────────────▼──────────── SteadyCore ────────┐
            │ Ports: HealthDataSource, CheckInStore          │
            │ Domain: DailyMetrics, CheckIn, Factor,         │
            │         ReadinessScore, Goals, WatchPayload    │
            │ ScoreEngine (pure), SleepMath, TrendMath       │
            │ DemoHealthDataSource, InMemoryCheckInStore     │
            └────────────────────────────────────────────────┘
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
See `docs/design/SPECS.md` § 1. Sleep 40, resting heart rate 30, steps 30. Each factor is rounded;
the score is their sum. If a factor is missing, the score is rescaled on the available factors and marked
**partial**; the displayed contributions are rescaled too, so they always add up to the score.

## Decisions
- [ADR 0001: ports and adapters](adr/0001-ports-adapters.md)
- [ADR 0002: XcodeGen](adr/0002-xcodegen.md)
