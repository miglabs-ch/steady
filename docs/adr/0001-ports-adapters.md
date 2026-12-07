# ADR 0001: Ports and adapters

- Status: accepted
- Date: 2026-12-07

## Context
Steady reads health data from HealthKit, stores check-ins with SwiftData and talks to the watch with
WatchConnectivity. None of these can run on Linux or in a plain unit test. The score logic is the part that
matters most and must be easy to test and to review. The app also needs a demo mode that works without any
Health permission, and stable screenshots.

## Options considered
1. **Call Apple frameworks from the views and view models.** Least code, but the score could only be tested
   on a simulator with fake HealthKit data, and demo mode would mean `if demo` branches everywhere.
2. **One “service” layer with protocols per framework, in the app target.** Testable, but the domain would
   still compile only for Apple platforms and would drift towards the frameworks it sits next to.
3. **Ports and adapters with a separate pure Swift package.** Chosen.

## Decision
- Keep the domain in a pure Swift package, `SteadyCore`, that imports only Foundation.
- Express every outside dependency as a small protocol (a *port*) in Core: `HealthDataSource`, `CheckInStore`.
- Implement the ports in `SteadyPlatform` (*adapters*: `HealthKitSource`, `SwiftDataCheckInStore`) and in
  Core for fakes (`DemoHealthDataSource`, `InMemoryCheckInStore`).
- Keep the score a pure function (`ScoreEngine`): input values in, `ReadinessScore` out. No clock, no I/O.
- Wire everything at each app entry point (composition root) with initialiser injection. No singletons.

## Consequences
- The score engine and the demo data are tested on Linux in CI, quickly and cheaply, with Swift Testing.
- Demo mode and screenshot mode are just other adapters: the UI does not know where the data comes from.
- HealthKit stays read-only by construction: the port has no write method.
- A little more code (protocols, mapping from `HKSample` to `DailyMetrics`) than calling HealthKit from views.
- Rule to keep: Core never imports an Apple-only framework. `swift test` on Linux in CI enforces it.
