import Foundation

/// Personal goals used by the score. Values are clamped to the ranges allowed in Settings.
public struct Goals: Codable, Sendable, Hashable {
    public static let sleepRange: ClosedRange<TimeInterval> = 6 * 3600...10 * 3600
    public static let sleepStep: TimeInterval = 30 * 60
    public static let stepsRange: ClosedRange<Int> = 2_000...20_000
    public static let stepsStep = 500

    public static let standard = Goals(sleep: 8 * 3600, steps: 8_000)

    /// Nightly sleep goal, in seconds (6 h to 10 h).
    public var sleep: TimeInterval {
        didSet { sleep = sleep.clamped(to: Self.sleepRange) }
    }

    /// Daily step goal (2 000 to 20 000).
    public var steps: Int {
        didSet { steps = steps.clamped(to: Self.stepsRange) }
    }

    public init(sleep: TimeInterval, steps: Int) {
        self.sleep = sleep.clamped(to: Self.sleepRange)
        self.steps = steps.clamped(to: Self.stepsRange)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
