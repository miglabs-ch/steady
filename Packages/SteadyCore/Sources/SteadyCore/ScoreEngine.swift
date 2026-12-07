import Foundation

/// Everything the engine needs to score one day. Built from `DailyMetrics` by `ScoreEngine.input(for:history:goals:calendar:)`.
public struct ScoreInput: Sendable, Hashable {
    /// Time asleep during the night ending on the scored day, in seconds.
    public var sleepDuration: TimeInterval?
    /// Resting heart rate of the scored day.
    public var restingHeartRate: Double?
    /// Resting heart rates of the previous days (up to 14), used as the personal baseline.
    public var restingHeartRateHistory: [Double]
    /// Steps of the previous (complete) day.
    public var yesterdaySteps: Int?
    public var goals: Goals

    public init(
        sleepDuration: TimeInterval?,
        restingHeartRate: Double?,
        restingHeartRateHistory: [Double],
        yesterdaySteps: Int?,
        goals: Goals = .standard
    ) {
        self.sleepDuration = sleepDuration
        self.restingHeartRate = restingHeartRate
        self.restingHeartRateHistory = restingHeartRateHistory
        self.yesterdaySteps = yesterdaySteps
        self.goals = goals
    }
}

/// Pure score computation (docs/design/SPECS.md § 1). No I/O, no clock, no randomness.
///
/// - Sleep, up to 40: `40 × min(duration ÷ goal, 1)`.
/// - Resting heart rate, up to 30: 30 at or below the 14-day average, minus 3 points per bpm above,
///   minimum 0. Missing until there are 3 days of history.
/// - Steps, up to 30: `30 × min(yesterday's steps ÷ goal, 1)`.
///
/// Each factor is rounded; the score is their sum. When a factor is missing, the score is the available
/// points divided by their maximum × 100, rounded, and marked partial.
public enum ScoreEngine {
    public static let baselineWindowDays = 14
    public static let minimumBaselineDays = 3
    public static let restingHeartRatePenaltyPerBpm = 3.0

    // MARK: Factors

    public static func sleepPoints(duration: TimeInterval, goal: TimeInterval) -> Int {
        guard goal > 0 else { return 0 }
        let ratio = min(max(duration / goal, 0), 1)
        return Int((Double(FactorKind.sleep.maxPoints) * ratio).rounded())
    }

    public static func restingHeartRatePoints(bpm: Double, baseline: Double) -> Int {
        let maxPoints = Double(FactorKind.restingHeartRate.maxPoints)
        let excess = max(bpm - baseline, 0)
        let points = max(maxPoints - restingHeartRatePenaltyPerBpm * excess, 0)
        return Int(points.rounded())
    }

    public static func stepsPoints(steps: Int, goal: Int) -> Int {
        guard goal > 0 else { return 0 }
        let ratio = min(max(Double(steps) / Double(goal), 0), 1)
        return Int((Double(FactorKind.steps.maxPoints) * ratio).rounded())
    }

    /// Personal resting heart rate baseline: mean of the history, if it has at least 3 values.
    public static func restingHeartRateBaseline(_ history: [Double]) -> Double? {
        let recent = history.suffix(baselineWindowDays)
        guard recent.count >= minimumBaselineDays else { return nil }
        return recent.reduce(0, +) / Double(recent.count)
    }

    // MARK: Score

    /// Scores one day. Returns `nil` when no factor is available.
    public static func score(_ input: ScoreInput) -> ReadinessScore? {
        var raw: [RawFactor] = []
        var missing: [FactorKind] = []

        if let duration = input.sleepDuration, duration > 0 {
            raw.append(RawFactor(kind: .sleep, points: sleepPoints(duration: duration, goal: input.goals.sleep),
                                 detail: .sleep(duration: duration, goal: input.goals.sleep)))
        } else {
            missing.append(.sleep)
        }

        if let bpm = input.restingHeartRate, let baseline = restingHeartRateBaseline(input.restingHeartRateHistory) {
            raw.append(RawFactor(kind: .restingHeartRate, points: restingHeartRatePoints(bpm: bpm, baseline: baseline),
                                 detail: .restingHeartRate(bpm: bpm, baseline: baseline)))
        } else {
            missing.append(.restingHeartRate)
        }

        if let steps = input.yesterdaySteps, steps >= 0 {
            raw.append(RawFactor(kind: .steps, points: stepsPoints(steps: steps, goal: input.goals.steps),
                                 detail: .steps(count: steps, goal: input.goals.steps)))
        } else {
            missing.append(.steps)
        }

        guard !raw.isEmpty else { return nil }

        let points = raw.map { $0.points }
        var value = points.reduce(0, +)
        var contributions = points
        if !missing.isEmpty {
            let rescaled = rescale(points: points, maxPoints: raw.map { $0.kind.maxPoints })
            value = rescaled.value
            contributions = rescaled.contributions
        }

        let factors = raw.indices.map { index in
            Factor(kind: raw[index].kind, points: raw[index].points,
                   contribution: contributions[index], detail: raw[index].detail)
        }
        return ReadinessScore(value: value, factors: factors, missing: missing)
    }

    private struct RawFactor {
        let kind: FactorKind
        let points: Int
        let detail: Factor.Detail
    }

    /// Rescales partial points on 100 and splits the rounded total between factors
    /// (largest remainder), so that the contributions add up exactly to the score.
    static func rescale(points: [Int], maxPoints: [Int]) -> (value: Int, contributions: [Int]) {
        let available = maxPoints.reduce(0, +)
        guard available > 0 else { return (0, points.map { _ in 0 }) }
        let exact = points.map { Double($0) * 100 / Double(available) }
        let value = Int(exact.reduce(0, +).rounded())
        var contributions = exact.map { Int($0.rounded(.down)) }
        var remainder = value - contributions.reduce(0, +)
        let order = exact.indices.sorted { lhs, rhs in
            let left = exact[lhs] - exact[lhs].rounded(.down)
            let right = exact[rhs] - exact[rhs].rounded(.down)
            return left == right ? lhs < rhs : left > right
        }
        var cursor = 0
        while remainder > 0, !order.isEmpty {
            contributions[order[cursor % order.count]] += 1
            remainder -= 1
            cursor += 1
        }
        return (value, contributions)
    }

    // MARK: From daily metrics

    /// Builds the engine input for `day` from a history of daily metrics.
    public static func input(for day: Date, history: [DailyMetrics], goals: Goals, calendar: Calendar) -> ScoreInput {
        let today = calendar.startOfDay(for: day)
        let byDay = Dictionary(history.map { (calendar.startOfDay(for: $0.day), $0) }, uniquingKeysWith: { first, _ in first })
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today.addingTimeInterval(-86_400)

        var baseline: [Double] = []
        for offset in stride(from: baselineWindowDays, through: 1, by: -1) {
            guard let previous = calendar.date(byAdding: .day, value: -offset, to: today),
                  let bpm = byDay[previous]?.restingHeartRate else { continue }
            baseline.append(bpm)
        }

        return ScoreInput(
            sleepDuration: byDay[today]?.sleepDuration,
            restingHeartRate: byDay[today]?.restingHeartRate,
            restingHeartRateHistory: baseline,
            yesterdaySteps: byDay[yesterday]?.steps,
            goals: goals
        )
    }

    public static func score(for day: Date, history: [DailyMetrics], goals: Goals, calendar: Calendar) -> ReadinessScore? {
        score(input(for: day, history: history, goals: goals, calendar: calendar))
    }

    /// Score of every day present in `history`, keyed by start of day.
    public static func dailyScores(history: [DailyMetrics], goals: Goals, calendar: Calendar) -> [Date: ReadinessScore] {
        var result: [Date: ReadinessScore] = [:]
        for metrics in history {
            let day = calendar.startOfDay(for: metrics.day)
            if let score = score(for: day, history: history, goals: goals, calendar: calendar) {
                result[day] = score
            }
        }
        return result
    }
}
