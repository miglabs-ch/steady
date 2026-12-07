import Foundation

/// Metrics that can be charted in Trends.
public enum TrendMetric: String, CaseIterable, Codable, Sendable, Hashable {
    case score
    case sleep
    case restingHeartRate
    case steps
    case energy
    case mood

    /// Fixed vertical scale, if any (score 0–100, check-in 1–5).
    public var fixedDomain: ClosedRange<Double>? {
        switch self {
        case .score: 0...100
        case .energy, .mood: 1...5
        case .sleep, .restingHeartRate, .steps: nil
        }
    }

    /// Energy and mood are drawn as points and lines, the others as bars.
    public var isRating: Bool { self == .energy || self == .mood }
}

/// One day of a chart. `value == nil` means no data that day.
public struct TrendPoint: Sendable, Hashable, Identifiable {
    public let day: Date
    public let value: Double?

    public var id: Date { day }

    public init(day: Date, value: Double?) {
        self.day = day
        self.value = value
    }
}

public enum TrendMath {
    /// Start of each of the `count` days ending on `day`, oldest first.
    public static func days(endingOn day: Date, count: Int, calendar: Calendar) -> [Date] {
        let end = calendar.startOfDay(for: day)
        return (0..<max(count, 0)).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
    }

    /// Values of `metric` for each day. Sleep is in hours, steps in steps, heart rate in bpm.
    public static func series(
        _ metric: TrendMetric,
        days: [Date],
        history: [DailyMetrics],
        scores: [Date: ReadinessScore],
        checkIns: [CheckIn],
        calendar: Calendar
    ) -> [TrendPoint] {
        let metricsByDay = Dictionary(history.map { (calendar.startOfDay(for: $0.day), $0) }, uniquingKeysWith: { first, _ in first })
        let checkInsByDay = Dictionary(checkIns.map { (calendar.startOfDay(for: $0.day), $0) }, uniquingKeysWith: { _, last in last })
        return days.map { day in
            let metrics = metricsByDay[day]
            let value: Double?
            switch metric {
            case .score: value = scores[day].map { Double($0.value) }
            case .sleep: value = metrics?.sleepDuration.map { $0 / 3600 }
            case .restingHeartRate: value = metrics?.restingHeartRate
            case .steps: value = metrics?.steps.map(Double.init)
            case .energy: value = checkInsByDay[day].map { Double($0.energy) }
            case .mood: value = checkInsByDay[day].map { Double($0.mood) }
            }
            return TrendPoint(day: day, value: value)
        }
    }

    /// Mean of the available values, `nil` if there is none.
    public static func average(_ points: [TrendPoint]) -> Double? {
        let values = points.compactMap(\.value)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Mean score of the `days` days before `day` (excluded), rounded.
    public static func average(before day: Date, days: Int, scores: [Date: ReadinessScore], calendar: Calendar) -> Int? {
        let start = calendar.startOfDay(for: day)
        let values = (1...max(days, 1)).compactMap { offset -> Int? in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: start) else { return nil }
            return scores[date]?.value
        }
        guard !values.isEmpty else { return nil }
        return Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
    }
}
