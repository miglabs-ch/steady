import Foundation

/// The daily form score, from 0 to 100.
public struct ReadinessScore: Codable, Sendable, Hashable {
    /// Score from 0 to 100. Equal to the sum of the factor contributions.
    public let value: Int
    /// Available factors, in `FactorKind` order.
    public let factors: [Factor]
    /// Factors without data. Not empty means the score is partial.
    public let missing: [FactorKind]

    public init(value: Int, factors: [Factor], missing: [FactorKind]) {
        self.value = value
        self.factors = factors
        self.missing = missing
    }

    /// A partial score is computed on fewer than three factors and must be shown as such.
    public var isPartial: Bool { !missing.isEmpty }

    public var band: ScoreBand { ScoreBand(score: value) }

    public func factor(_ kind: FactorKind) -> Factor? {
        factors.first { $0.kind == kind }
    }
}

/// Label shown with the number. No medical meaning.
public enum ScoreBand: String, Codable, Sendable, CaseIterable {
    /// 0–39: “Easy day”.
    case easy
    /// 40–69: “Steady day”.
    case steady
    /// 70–100: “Strong day”.
    case strong

    public init(score: Int) {
        switch score {
        case ..<40: self = .easy
        case ..<70: self = .steady
        default: self = .strong
        }
    }
}
