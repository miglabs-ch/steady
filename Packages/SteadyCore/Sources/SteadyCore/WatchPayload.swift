import Foundation

/// Snapshot sent from the iPhone to the watch, and stored for the complication.
public struct WatchPayload: Codable, Sendable, Hashable {
    public var day: Date
    public var status: TodayStatus
    public var score: ReadinessScore?
    public var checkIn: CheckIn?
    public var isDemo: Bool
    public var generatedAt: Date

    public init(day: Date, status: TodayStatus, score: ReadinessScore?, checkIn: CheckIn?, isDemo: Bool, generatedAt: Date) {
        self.day = day
        self.status = status
        self.score = score
        self.checkIn = checkIn
        self.isDemo = isDemo
        self.generatedAt = generatedAt
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return try encoder.encode(self)
    }

    public static func decoded(from data: Data) throws -> WatchPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(WatchPayload.self, from: data)
    }
}

/// Check-in sent from the watch to the iPhone.
public extension CheckIn {
    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return try encoder.encode(self)
    }

    static func decoded(from data: Data) throws -> CheckIn {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(CheckIn.self, from: data)
    }
}
