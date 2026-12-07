# ADR 0001: Ports and adapters

- Status: accepted
- Date: 2026-12-07

## Context
Steady reads health data from HealthKit, stores check-ins with SwiftData and talks to the watch with
WatchConnectivity. None of these can run on Linux or in a plain unit test. The score logic is the part that
matters most and must be easy to test and to review.

## Decision
- Keep the domain in a pure Swift package, `SteadyCore`, that imports only Foundation.
- Express every outside dependency as a small protocol (a *port*) in Core: `HealthDataSource`, `CheckInStore`.
- Implement the ports in `SteadyPlatform` (*adapters*) and in Core for fakes (`DemoHealthDataSource`,
  `InMemoryCheckInStore`).
- Wire everything at the app entry point with initialiser injection. No singletons.

## Consequences
- The score engine and the demo data are tested on Linux in CI, quickly and cheaply.
- Demo mode is just another adapter: the UI does not know where the data comes from.
- A little more code (protocols, mapping) than calling HealthKit from views.
