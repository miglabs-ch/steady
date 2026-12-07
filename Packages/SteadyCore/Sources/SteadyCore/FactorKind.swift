/// The three factors of the form score, in their fixed display order (ring, legend, cards).
public enum FactorKind: String, CaseIterable, Codable, Sendable, Hashable {
    case sleep
    case restingHeartRate
    case steps

    /// Maximum number of points this factor can bring to the score (sum = 100).
    public var maxPoints: Int {
        switch self {
        case .sleep: 40
        case .restingHeartRate: 30
        case .steps: 30
        }
    }
}
