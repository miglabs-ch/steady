import Foundation

/// One factor of a computed score.
public struct Factor: Codable, Sendable, Hashable, Identifiable {
    /// What the factor was computed from, for display (“80 % of your 8 h goal”).
    public enum Detail: Codable, Sendable, Hashable {
        case sleep(duration: TimeInterval, goal: TimeInterval)
        case restingHeartRate(bpm: Double, baseline: Double)
        case steps(count: Int, goal: Int)
    }

    public let kind: FactorKind
    /// Points earned, from 0 to `kind.maxPoints`.
    public let points: Int
    /// Points shown in the ring. Equal to `points` for a complete score; rescaled on the available
    /// factors for a partial score. The contributions of a score always add up to its value.
    public let contribution: Int
    public let detail: Detail

    public var id: FactorKind { kind }
    public var maxPoints: Int { kind.maxPoints }

    /// Share of the maximum, from 0 to 1 (progress bars).
    public var progress: Double { Double(points) / Double(maxPoints) }

    public init(kind: FactorKind, points: Int, contribution: Int, detail: Detail) {
        self.kind = kind
        self.points = points
        self.contribution = contribution
        self.detail = detail
    }

    /// Ratio of the goal reached (sleep, steps), not capped. `nil` for resting heart rate.
    public var goalRatio: Double? {
        switch detail {
        case let .sleep(duration, goal):
            guard goal > 0 else { return nil }
            return duration / goal
        case let .steps(count, goal):
            guard goal > 0 else { return nil }
            return Double(count) / Double(goal)
        case .restingHeartRate:
            return nil
        }
    }
}
