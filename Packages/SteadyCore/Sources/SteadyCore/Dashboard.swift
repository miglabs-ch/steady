import Foundation

/// What the Today screen (iPhone, iPad, watch) should show.
public enum TodayStatus: String, Codable, Sendable, Hashable {
    /// A score is available (complete or partial).
    case ready
    /// No night of sleep recorded yet: the score arrives tomorrow morning.
    case firstDay
    /// Health mode, and no sample at all over 14 days: access is most likely denied.
    case accessDenied
    /// Data exists, but nothing to score today yet.
    case noData
}

/// Pure summary of the recent history, used by the Today and Trends screens.
public struct Dashboard: Sendable, Hashable {
    public static let calibrationDays = 7
    public static let accessCheckDays = 14

    public let day: Date
    public let status: TodayStatus
    public let score: ReadinessScore?
    /// Mean score of the 7 days before `day`, rounded. `nil` without any score in that window.
    public let sevenDayAverage: Int?
    /// Days with data, capped at 7. Below 7, the “Calibrating” card is shown.
    public let calibratedDays: Int
    public let today: DailyMetrics?
    /// Scores of every day of the history, keyed by start of day.
    public let scores: [Date: ReadinessScore]

    public var isCalibrating: Bool { calibratedDays < Self.calibrationDays }

    public init(day: Date, history: [DailyMetrics], goals: Goals, isDemo: Bool, calendar: Calendar) {
        let today = calendar.startOfDay(for: day)
        let scores = ScoreEngine.dailyScores(history: history, goals: goals, calendar: calendar)
        let score = scores[today]

        let recentStart = calendar.date(byAdding: .day, value: -(Self.accessCheckDays - 1), to: today) ?? today
        let hasRecentData = history.contains { $0.hasAnyValue && $0.day >= recentStart && $0.day <= today }
        let hasAnySleep = history.contains { $0.sleepDuration != nil }

        let status: TodayStatus
        if !isDemo && !hasRecentData {
            status = .accessDenied
        } else if !hasAnySleep {
            status = .firstDay
        } else if score == nil {
            status = .noData
        } else {
            status = .ready
        }

        self.day = today
        self.status = status
        self.score = score
        self.scores = scores
        self.today = history.first { calendar.isDate($0.day, inSameDayAs: today) }
        self.sevenDayAverage = TrendMath.average(before: today, days: 7, scores: scores, calendar: calendar)
        self.calibratedDays = min(history.filter(\.hasAnyValue).count, Self.calibrationDays)
    }

    /// Difference between today’s score and the 7-day average, if both exist.
    public var deltaFromAverage: Int? {
        guard let score, let sevenDayAverage else { return nil }
        return score.value - sevenDayAverage
    }
}
