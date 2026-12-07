#if DEBUG
import Foundation
import SteadyCore
import SteadyPlatform

/// Debug-only launch option used by `scripts/export-screenshots.sh`: `-screenshots today|checkin`.
/// The watch shows today’s demo score without the iPhone link and without touching the shared snapshot.
/// Release builds do not contain this code.
enum WatchScreenshotScene: String, CaseIterable {
    case today
    case checkIn = "checkin"

    static let launchArgument = "-screenshots"

    static func fromLaunchArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> WatchScreenshotScene? {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else {
            return nil
        }
        return WatchScreenshotScene(rawValue: arguments[index + 1])
    }
}

extension WatchModel {
    /// Watch model filled with today’s demo payload, as the iPhone would send it in demo mode.
    static func screenshotDemo(calendar: Calendar = .autoupdatingCurrent) -> WatchModel {
        let now = Date()
        let demo = DemoHealthDataSource()
        let history = demo.metrics(endingOn: now, calendar: calendar)
        let dashboard = Dashboard(day: now, history: history, goals: .standard, isDemo: true, calendar: calendar)
        let payload = WatchPayload(day: dashboard.day, status: dashboard.status, score: dashboard.score,
                                   checkIn: nil, isDemo: true, generatedAt: now)
        return WatchModel(sync: WatchSync(session: nil), snapshots: SharedSnapshotStore(suiteName: "screenshots"),
                          calendar: calendar, initialPayload: payload)
    }
}
#endif
