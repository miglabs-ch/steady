import Foundation
import Testing
@testable import SteadyCore

@Suite("Dashboard and trends")
struct DashboardTests {
    private let demo = DemoHealthDataSource().metrics(endingOn: referenceDate, calendar: utc)

    @Test("Demo data → ready, with a 7-day average")
    func demoReady() throws {
        let dashboard = Dashboard(day: referenceDate, history: demo, goals: .standard, isDemo: true, calendar: utc)
        #expect(dashboard.status == .ready)
        #expect(dashboard.score != nil)
        #expect(dashboard.sevenDayAverage != nil)
        #expect(!dashboard.isCalibrating)
        let delta = try #require(dashboard.deltaFromAverage)
        #expect(delta == (dashboard.score?.value ?? 0) - (dashboard.sevenDayAverage ?? 0))
    }

    @Test("Health mode without any sample → access denied")
    func accessDenied() {
        let dashboard = Dashboard(day: referenceDate, history: [], goals: .standard, isDemo: false, calendar: utc)
        #expect(dashboard.status == .accessDenied)
    }

    @Test("Steps but no night yet → first day, calibrating")
    func firstDay() {
        let history = [DailyMetrics(day: day(0), steps: 2_000)]
        let dashboard = Dashboard(day: referenceDate, history: history, goals: .standard, isDemo: false, calendar: utc)
        #expect(dashboard.status == .firstDay)
        #expect(dashboard.isCalibrating)
        #expect(dashboard.calibratedDays == 1)
    }

    @Test("Data in the past but nothing for today → no data")
    func noDataToday() {
        let history = [DailyMetrics(day: day(-3), sleepDuration: 7 * hour)]
        let dashboard = Dashboard(day: referenceDate, history: history, goals: .standard, isDemo: false, calendar: utc)
        #expect(dashboard.status == .noData)
        #expect(dashboard.score == nil)
    }

    @Test("Seven-day average excludes today and skips empty days")
    func sevenDayAverage() {
        let scores: [Date: ReadinessScore] = [
            day(0): ReadinessScore(value: 10, factors: [], missing: []),
            day(-1): ReadinessScore(value: 80, factors: [], missing: []),
            day(-2): ReadinessScore(value: 71, factors: [], missing: []),
            day(-8): ReadinessScore(value: 0, factors: [], missing: []),
        ]
        #expect(TrendMath.average(before: day(0), days: 7, scores: scores, calendar: utc) == 76)
        #expect(TrendMath.average(before: day(-20), days: 7, scores: scores, calendar: utc) == nil)
    }

    @Test("Series has one point per day, nil when there is no data")
    func series() {
        let days = TrendMath.days(endingOn: referenceDate, count: 7, calendar: utc)
        #expect(days.count == 7)
        #expect(days.last == day(0))
        let checkIns = [CheckIn(day: day(-1), energy: 4, mood: 2, updatedAt: referenceDate)]
        let energy = TrendMath.series(.energy, days: days, history: [], scores: [:], checkIns: checkIns, calendar: utc)
        #expect(energy.compactMap(\.value) == [4])
        #expect(TrendMath.average(energy) == 4)

        let sleep = TrendMath.series(.sleep, days: days, history: demo, scores: [:], checkIns: [], calendar: utc)
        #expect(sleep.last?.value == 6.4)
        #expect(TrendMath.average([TrendPoint(day: day(0), value: nil)]) == nil)
    }

    @Test("Watch payload round-trips through JSON")
    func payloadCodable() throws {
        let dashboard = Dashboard(day: referenceDate, history: demo, goals: .standard, isDemo: true, calendar: utc)
        let payload = WatchPayload(day: dashboard.day, status: dashboard.status, score: dashboard.score,
                                   checkIn: nil, isDemo: true, generatedAt: referenceDate)
        #expect(try WatchPayload.decoded(from: payload.encoded()) == payload)
    }
}
