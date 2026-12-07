import Foundation
import SteadyCore
import SwiftUI

enum DataSourceKind: String, CaseIterable, Identifiable, Sendable {
    case health
    case demo

    var id: String { rawValue }
}

enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .dark: .dark
        case .light: .light
        }
    }
}

/// User settings, persisted in `UserDefaults` (injected).
@MainActor
@Observable
final class AppSettings {
    private enum Key {
        static let onboardingDone = "onboardingDone"
        static let source = "source"
        static let sleepGoal = "sleepGoal"
        static let stepGoal = "stepGoal"
        static let theme = "theme"
        static let all = [onboardingDone, source, sleepGoal, stepGoal, theme]
    }

    private let defaults: UserDefaults

    var onboardingDone: Bool {
        didSet { defaults.set(onboardingDone, forKey: Key.onboardingDone) }
    }

    var source: DataSourceKind {
        didSet { defaults.set(source.rawValue, forKey: Key.source) }
    }

    /// Nightly sleep goal, in seconds.
    var sleepGoal: TimeInterval {
        didSet { defaults.set(sleepGoal, forKey: Key.sleepGoal) }
    }

    var stepGoal: Int {
        didSet { defaults.set(stepGoal, forKey: Key.stepGoal) }
    }

    var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: Key.theme) }
    }

    var goals: Goals { Goals(sleep: sleepGoal, steps: stepGoal) }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        onboardingDone = defaults.bool(forKey: Key.onboardingDone)
        source = defaults.string(forKey: Key.source).flatMap(DataSourceKind.init(rawValue:)) ?? .health
        let storedSleep = defaults.double(forKey: Key.sleepGoal)
        sleepGoal = storedSleep > 0 ? storedSleep : Goals.standard.sleep
        let storedSteps = defaults.integer(forKey: Key.stepGoal)
        stepGoal = storedSteps > 0 ? storedSteps : Goals.standard.steps
        theme = defaults.string(forKey: Key.theme).flatMap(AppTheme.init(rawValue:)) ?? .system
    }

    /// Back to factory settings (“Delete everything”).
    func reset() {
        Key.all.forEach(defaults.removeObject(forKey:))
        onboardingDone = false
        source = .health
        sleepGoal = Goals.standard.sleep
        stepGoal = Goals.standard.steps
        theme = .system
        Key.all.forEach(defaults.removeObject(forKey:))
    }
}
