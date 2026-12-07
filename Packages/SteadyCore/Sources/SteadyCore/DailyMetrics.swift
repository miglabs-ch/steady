import Foundation

/// Raw health values for one calendar day, as read from a `HealthDataSource`.
///
/// - `sleepDuration`: time asleep during the night that **ends** on this day, in seconds.
/// - `restingHeartRate`: resting heart rate of the day, in beats per minute.
/// - `steps`: steps of the whole calendar day (today: so far).
public struct DailyMetrics: Codable, Sendable, Hashable, Identifiable {
    /// Start of the day, in the calendar used to read the data.
    public var day: Date
    public var sleepDuration: TimeInterval?
    public var restingHeartRate: Double?
    public var steps: Int?

    public var id: Date { day }

    public init(day: Date, sleepDuration: TimeInterval? = nil, restingHeartRate: Double? = nil, steps: Int? = nil) {
        self.day = day
        self.sleepDuration = sleepDuration
        self.restingHeartRate = restingHeartRate
        self.steps = steps
    }

    /// `true` when at least one value is present.
    public var hasAnyValue: Bool {
        sleepDuration != nil || restingHeartRate != nil || steps != nil
    }
}
