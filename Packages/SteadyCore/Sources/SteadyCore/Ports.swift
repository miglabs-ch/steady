import Foundation

/// Errors a health data source can report.
public enum HealthDataError: Error, Sendable, Equatable {
    /// Health data is not available on this device (for example some iPads).
    case unavailable
    /// The authorization request failed.
    case authorizationFailed
    /// A query failed.
    case queryFailed
}

/// Port: read-only access to daily health metrics.
/// Adapters: `HealthKitSource` (SteadyPlatform) and `DemoHealthDataSource`.
public protocol HealthDataSource: Sendable {
    /// `true` for made-up data. The UI then shows the “Sample data” chip.
    var isDemo: Bool { get }

    /// Asks for read access. Never asks for write access.
    func requestAuthorization() async throws

    /// Daily metrics for the `days` days ending on `day` (included), oldest first.
    /// Days without any value may be omitted.
    func dailyMetrics(endingOn day: Date, days: Int, calendar: Calendar) async throws -> [DailyMetrics]
}

/// Port: local storage of check-ins. Main actor, like the UI that uses it.
/// Adapters: `SwiftDataCheckInStore` (SteadyPlatform) and `InMemoryCheckInStore`.
@MainActor
public protocol CheckInStore: AnyObject {
    /// Check-ins whose day is between `start` and `end` (both included), oldest first.
    func checkIns(from start: Date, through end: Date) throws -> [CheckIn]

    /// Check-in of a given day, if any.
    func checkIn(on day: Date) throws -> CheckIn?

    /// Inserts or replaces the check-in of `checkIn.day`.
    func save(_ checkIn: CheckIn) throws

    /// Deletes every check-in.
    func deleteAll() throws
}
