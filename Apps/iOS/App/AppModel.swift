import Foundation
import Observation
import SteadyCore
import SteadyPlatform

enum AppSection: String, CaseIterable, Hashable, Identifiable {
    case today
    case trends
    case settings

    var id: String { rawValue }
}

enum TrendPeriod: Int, CaseIterable, Hashable, Identifiable {
    case week = 7
    case month = 30

    var id: Int { rawValue }
}

/// App state and use cases. Every dependency is injected: health source, check-in store, watch link, clock.
@MainActor
@Observable
final class AppModel {
    /// Days read from the source: 30 shown + 14 for the resting heart rate baseline.
    static let historyDays = 44

    let settings: AppSettings
    let calendar: Calendar

    private let health: any HealthDataSource
    private let demo: DemoHealthDataSource
    private let store: any CheckInStore
    private let watch: WatchSync?
    private let now: @Sendable () -> Date

    private(set) var history: [DailyMetrics] = []
    private(set) var dashboard: Dashboard?
    private(set) var checkIns: [CheckIn] = []
    private(set) var isLoading = false

    // Navigation and presentation state, shared by iPhone and iPad layouts and by menu commands.
    var section: AppSection = .today
    var isCheckInPresented = false
    var isScoreInfoPresented = false
    var trendsPeriod: TrendPeriod = .week
    var trendsMetric: TrendMetric = .score
    var trendsSelectedDay: Date?
    /// iPad: start with the sidebar collapsed (used by the debug screenshot mode).
    var isSidebarCollapsed = false

    init(
        settings: AppSettings,
        health: any HealthDataSource,
        demo: DemoHealthDataSource = DemoHealthDataSource(),
        store: any CheckInStore,
        watch: WatchSync?,
        calendar: Calendar,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.settings = settings
        self.health = health
        self.demo = demo
        self.store = store
        self.watch = watch
        self.calendar = calendar
        self.now = now

        watch?.onCheckIn = { [weak self] checkIn in
            self?.save(checkIn)
        }
        watch?.activate()
    }

    // MARK: Derived state

    var isDemo: Bool { settings.source == .demo }

    var today: Date { calendar.startOfDay(for: now()) }

    var todayCheckIn: CheckIn? {
        checkIns.first { calendar.isDate($0.day, inSameDayAs: today) }
    }

    func metrics(on day: Date) -> DailyMetrics? {
        history.first { calendar.isDate($0.day, inSameDayAs: day) }
    }

    func score(on day: Date) -> ReadinessScore? {
        dashboard?.scores[calendar.startOfDay(for: day)]
    }

    func checkIn(on day: Date) -> CheckIn? {
        checkIns.first { calendar.isDate($0.day, inSameDayAs: day) }
    }

    func trendDays(_ period: TrendPeriod) -> [Date] {
        TrendMath.days(endingOn: today, count: period.rawValue, calendar: calendar)
    }

    func series(_ metric: TrendMetric, period: TrendPeriod) -> [TrendPoint] {
        TrendMath.series(metric, days: trendDays(period), history: history,
                         scores: dashboard?.scores ?? [:], checkIns: checkIns, calendar: calendar)
    }

    // MARK: Use cases

    /// Reads the selected source again and recomputes everything.
    func refresh() async {
        guard settings.onboardingDone else { return }
        isLoading = true
        defer { isLoading = false }

        let source: any HealthDataSource = isDemo ? demo : health
        let day = now()
        do {
            history = try await source.dailyMetrics(endingOn: day, days: Self.historyDays, calendar: calendar)
        } catch {
            history = []
        }
        recompute()
        reloadCheckIns()
        pushToWatch()
    }

    /// Recomputes scores without reading the source again (for example after a goal change).
    func recompute() {
        dashboard = Dashboard(day: now(), history: history, goals: settings.goals, isDemo: isDemo, calendar: calendar)
        pushToWatch()
    }

    func completeOnboarding(with source: DataSourceKind) async {
        settings.source = source
        if source == .health {
            try? await health.requestAuthorization()
        }
        settings.onboardingDone = true
        section = .today
        await refresh()
    }

    func select(source: DataSourceKind) async {
        guard source != settings.source else { return }
        settings.source = source
        if source == .health {
            try? await health.requestAuthorization()
        }
        await refresh()
    }

    func save(_ checkIn: CheckIn) {
        do {
            try store.save(checkIn)
        } catch {
            assertionFailure("Check-in not saved: \(error)")
        }
        reloadCheckIns()
        pushToWatch()
    }

    /// Makes a check-in for today, keeping the identity of an existing one.
    func saveToday(energy: Int, mood: Int, note: String) {
        let existing = todayCheckIn
        save(CheckIn(id: existing?.id ?? UUID(), day: today, energy: energy, mood: mood, note: note, updatedAt: now()))
    }

    /// Deletes check-ins and settings, on this device and on the watch. Health data is never touched.
    func deleteEverything() {
        try? store.deleteAll()
        settings.reset()
        history = []
        checkIns = []
        dashboard = nil
        section = .today
        trendsSelectedDay = nil
        watch?.send(WatchPayload(day: today, status: .noData, score: nil, checkIn: nil, isDemo: false, generatedAt: now()))
    }

    // MARK: Private

    private func reloadCheckIns() {
        let start = calendar.date(byAdding: .day, value: -(Self.historyDays - 1), to: today) ?? today
        var result = (try? store.checkIns(from: start, through: today)) ?? []
        if isDemo {
            let stored = Set(result.map(\.day))
            result += demo.sampleCheckIns(endingOn: today, calendar: calendar).filter { !stored.contains($0.day) }
            result.sort { $0.day < $1.day }
        }
        checkIns = result
    }

    private func pushToWatch() {
        guard let watch, let dashboard else { return }
        watch.send(WatchPayload(day: dashboard.day, status: dashboard.status, score: dashboard.score,
                                checkIn: todayCheckIn, isDemo: isDemo, generatedAt: now()))
    }
}
