import SteadyCore
import SwiftUI

public extension FactorKind {
    /// Full name: « Sommeil », « FC au repos », « Pas ».
    var title: String {
        switch self {
        case .sleep: String(localized: "Sommeil")
        case .restingHeartRate: String(localized: "FC au repos")
        case .steps: String(localized: "Pas")
        }
    }

    /// Short name for complications: « Sommeil », « FC », « Pas ».
    var shortTitle: String {
        switch self {
        case .sleep: String(localized: "Sommeil")
        case .restingHeartRate: String(localized: "FC")
        case .steps: String(localized: "Pas")
        }
    }

    var symbol: String {
        switch self {
        case .sleep: "moon.zzz.fill"
        case .restingHeartRate: "heart.fill"
        case .steps: "figure.walk"
        }
    }

    var color: Color {
        switch self {
        case .sleep: SteadyColor.sleep
        case .restingHeartRate: SteadyColor.heart
        case .steps: SteadyColor.steps
        }
    }
}

public extension ScoreBand {
    /// « Journée calme / régulière / en forme ». Always shown with the number. No medical meaning.
    var title: String {
        switch self {
        case .easy: String(localized: "Journée calme")
        case .steady: String(localized: "Journée régulière")
        case .strong: String(localized: "Journée en forme")
        }
    }
}

public extension TrendMetric {
    /// Chip label in Trends.
    var title: String {
        switch self {
        case .score: String(localized: "Score")
        case .sleep: String(localized: "Sommeil")
        case .restingHeartRate: String(localized: "FC repos")
        case .steps: String(localized: "Pas")
        case .energy: String(localized: "Énergie")
        case .mood: String(localized: "Humeur")
        }
    }

    var color: Color {
        switch self {
        case .score: SteadyColor.accent
        case .sleep: SteadyColor.sleep
        case .restingHeartRate: SteadyColor.heart
        case .steps: SteadyColor.steps
        case .energy: SteadyColor.energy
        case .mood: SteadyColor.mood
        }
    }

    var symbol: String {
        switch self {
        case .score: "circle.dashed"
        case .sleep: "moon.zzz.fill"
        case .restingHeartRate: "heart.fill"
        case .steps: "figure.walk"
        case .energy: "bolt.fill"
        case .mood: "face.smiling"
        }
    }
}

/// Words for check-in ratings (1–5).
public enum RatingWords {
    public static func energy(_ value: Int) -> String {
        switch value {
        case 1: String(localized: "Très basse")
        case 2: String(localized: "Basse")
        case 3: String(localized: "Moyenne")
        case 4: String(localized: "Bonne")
        default: String(localized: "Très bonne")
        }
    }

    public static func mood(_ value: Int) -> String {
        switch value {
        case 1: String(localized: "Très mauvaise")
        case 2: String(localized: "Mauvaise")
        case 3: String(localized: "Neutre")
        case 4: String(localized: "Bonne")
        default: String(localized: "Très bonne")
        }
    }
}
