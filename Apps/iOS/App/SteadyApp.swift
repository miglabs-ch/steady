import SteadyCore
import SteadyPlatform
import SwiftData
import SwiftUI

/// Composition root: the only place where adapters are created and injected.
@main
struct SteadyApp: App {
    @State private var model: AppModel

    init() {
        #if DEBUG
        if let scene = ScreenshotScene.fromLaunchArguments() {
            _model = State(initialValue: scene.makeModel())
            return
        }
        #endif
        let container: ModelContainer
        do {
            container = try SwiftDataCheckInStore.makeContainer()
        } catch {
            // The on-disk store could not be opened: keep the app usable for this session.
            do {
                container = try SwiftDataCheckInStore.makeContainer(inMemory: true)
            } catch {
                fatalError("Unable to create the check-in store: \(error)")
            }
        }
        _model = State(initialValue: AppModel(
            settings: AppSettings(defaults: .standard),
            health: HealthKitSource(),
            store: SwiftDataCheckInStore(container: container),
            watch: WatchSync(),
            calendar: .autoupdatingCurrent
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
        .commands {
            SteadyCommands(model: model)
        }
    }
}
