import Foundation
import SteadyCore
import Testing
@testable import Steady

@Suite("AppModel")
@MainActor
struct AppModelTests {
    private let reference = Date(timeIntervalSince1970: 1_796_635_800) // 07.12.2026

    private func makeModel(store: InMemoryCheckInStore = InMemoryCheckInStore()) throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "SteadyTests-\(UUID().uuidString)"))
        let settings = AppSettings(defaults: defaults)
        settings.source = .demo
        settings.onboardingDone = true
        let reference = reference
        return AppModel(settings: settings, health: DemoHealthDataSource(), store: store, watch: nil,
                        calendar: Calendar(identifier: .gregorian), now: { reference })
    }

    @Test("Demo mode gives a ready dashboard with sample check-ins")
    func demoRefresh() async throws {
        let model = try makeModel()
        await model.refresh()
        #expect(model.dashboard?.status == .ready)
        #expect(model.dashboard?.score != nil)
        #expect(!model.checkIns.isEmpty)
        #expect(model.todayCheckIn == nil)
        #expect(model.series(.score, period: .month).count == 30)
    }

    @Test("Saving today’s check-in twice keeps one check-in")
    func saveToday() async throws {
        let store = InMemoryCheckInStore()
        let model = try makeModel(store: store)
        await model.refresh()
        model.saveToday(energy: 4, mood: 3, note: "")
        model.saveToday(energy: 5, mood: 5, note: "Super")
        #expect(model.todayCheckIn?.energy == 5)
        #expect(try store.checkIns(from: model.today, through: model.today).count == 1)
    }

    @Test("Delete everything resets settings and check-ins")
    func deleteEverything() async throws {
        let store = InMemoryCheckInStore()
        let model = try makeModel(store: store)
        await model.refresh()
        model.saveToday(energy: 4, mood: 3, note: "")
        model.settings.stepGoal = 12_000
        model.deleteEverything()
        #expect(!model.settings.onboardingDone)
        #expect(model.settings.stepGoal == Goals.standard.steps)
        #expect(model.dashboard == nil)
        #expect(try store.checkIns(from: .distantPast, through: .distantFuture).isEmpty)
    }

    @Test("Changing a goal recomputes the score")
    func goalChange() async throws {
        let model = try makeModel()
        await model.refresh()
        let before = try #require(model.dashboard?.score?.factor(.steps)?.points)
        model.settings.stepGoal = 20_000
        model.recompute()
        let after = try #require(model.dashboard?.score?.factor(.steps)?.points)
        #expect(after < before)
    }
}

#if DEBUG
/// The debug screenshot mode goes through the real SwiftData store, created in a local variable:
/// these tests catch a store that does not keep its container alive (SIGTRAP on the first fetch).
@Suite("Screenshot mode")
@MainActor
struct ScreenshotModeTests {
    @Test("Launch arguments select the scene")
    func launchArguments() {
        #expect(ScreenshotScene.fromLaunchArguments(["Steady", "-screenshots", "today"]) == .today)
        #expect(ScreenshotScene.fromLaunchArguments(["Steady", "-screenshots", "checkin", "-AppleLanguages", "(en)"])
            == .checkIn)
        #expect(ScreenshotScene.fromLaunchArguments(["Steady", "-screenshots", "pad-columns"]) == .padColumns)
        #expect(ScreenshotScene.fromLaunchArguments(["Steady", "-screenshots"]) == nil)
        #expect(ScreenshotScene.fromLaunchArguments(["Steady", "-screenshots", "nope"]) == nil)
        #expect(ScreenshotScene.fromLaunchArguments(["Steady"]) == nil)
    }

    @Test("Every scene loads the demo data and accepts a check-in", arguments: ScreenshotScene.allCases)
    func sceneModel(scene: ScreenshotScene) async throws {
        let model = scene.makeModel()
        #expect(model.isDemo)
        #expect(model.settings.onboardingDone)
        await model.refresh()
        #expect(model.dashboard?.status == .ready)
        #expect(!model.checkIns.isEmpty)
        model.saveToday(energy: 4, mood: 3, note: "")
        #expect(model.todayCheckIn?.energy == 4)
    }
}
#endif
