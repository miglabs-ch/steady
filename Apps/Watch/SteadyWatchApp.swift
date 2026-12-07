import SteadyCore
import SteadyPlatform
import SwiftUI

@main
struct SteadyWatchApp: App {
    @State private var model: WatchModel
    private let startsInCheckIn: Bool

    init() {
        #if DEBUG
        if let scene = WatchScreenshotScene.fromLaunchArguments() {
            _model = State(initialValue: .screenshotDemo())
            startsInCheckIn = scene == .checkIn
            return
        }
        #endif
        _model = State(initialValue: WatchModel(sync: WatchSync(), snapshots: SharedSnapshotStore()))
        startsInCheckIn = false
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if startsInCheckIn {
                    WatchCheckInView(initialEnergy: 4, initialMood: 3)
                } else {
                    WatchTodayView()
                }
            }
            .environment(model)
        }
    }
}
