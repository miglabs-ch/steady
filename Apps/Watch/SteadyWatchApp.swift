import SteadyCore
import SteadyPlatform
import SwiftUI

@main
struct SteadyWatchApp: App {
    @State private var model = WatchModel(sync: WatchSync(), snapshots: SharedSnapshotStore())

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WatchTodayView()
            }
            .environment(model)
        }
    }
}
