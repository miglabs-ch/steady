#if DEBUG
import Foundation
import SteadyCore
import SteadyPlatform
import SwiftData

/// Debug-only launch option used by `scripts/export-screenshots.sh`:
/// `-screenshots today|checkin|trends|pad-columns`.
/// The app starts in demo mode with throwaway settings, an in-memory store and no watch link,
/// so a screenshot run never reads or writes real data. Release builds do not contain this code.
enum ScreenshotScene: String, CaseIterable {
    case today
    case checkIn = "checkin"
    case trends
    /// iPad: Today and Trends side by side, sidebar collapsed so the columns fit in portrait.
    case padColumns = "pad-columns"

    static let launchArgument = "-screenshots"

    static func fromLaunchArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> ScreenshotScene? {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else {
            return nil
        }
        return ScreenshotScene(rawValue: arguments[index + 1])
    }

    @MainActor
    func makeModel() -> AppModel {
        let suite = "screenshots"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let settings = AppSettings(defaults: defaults)
        settings.onboardingDone = true
        settings.source = .demo

        let container: ModelContainer
        do {
            container = try SwiftDataCheckInStore.makeContainer(inMemory: true)
        } catch {
            fatalError("Unable to create the in-memory check-in store: \(error)")
        }

        let model = AppModel(
            settings: settings,
            health: DemoHealthDataSource(),
            store: SwiftDataCheckInStore(container: container),
            watch: nil,
            calendar: .autoupdatingCurrent
        )
        switch self {
        case .today:
            model.section = .today
        case .checkIn:
            model.section = .today
            model.isCheckInPresented = true
        case .trends:
            model.section = .trends
        case .padColumns:
            model.section = .today
            model.isSidebarCollapsed = true
        }
        return model
    }
}
#endif
