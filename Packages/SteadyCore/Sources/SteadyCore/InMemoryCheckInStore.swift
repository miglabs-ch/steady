import Foundation

/// In-memory `CheckInStore`, for tests and previews.
@MainActor
public final class InMemoryCheckInStore: CheckInStore {
    private var byDay: [Date: CheckIn] = [:]

    public init(_ checkIns: [CheckIn] = []) {
        for checkIn in checkIns {
            byDay[checkIn.day] = checkIn
        }
    }

    public func checkIns(from start: Date, through end: Date) throws -> [CheckIn] {
        byDay.values
            .filter { $0.day >= start && $0.day <= end }
            .sorted { $0.day < $1.day }
    }

    public func checkIn(on day: Date) throws -> CheckIn? {
        byDay[day]
    }

    public func save(_ checkIn: CheckIn) throws {
        byDay[checkIn.day] = checkIn
    }

    public func deleteAll() throws {
        byDay.removeAll()
    }
}
