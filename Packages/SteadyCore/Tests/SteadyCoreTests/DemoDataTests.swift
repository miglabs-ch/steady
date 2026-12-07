import Foundation
import Testing
@testable import SteadyCore

@Suite("DemoHealthDataSource")
struct DemoDataTests {
    private let source = DemoHealthDataSource()

    @Test("30 consecutive days ending today, oldest first")
    func thirtyDays() async throws {
        let metrics = try await source.dailyMetrics(endingOn: referenceDate, days: 30, calendar: utc)
        #expect(metrics.count == 30)
        #expect(metrics.first?.day == day(-29))
        #expect(metrics.last?.day == day(0))
        let consecutive = zip(metrics, metrics.dropFirst()).allSatisfy { pair in
            utc.date(byAdding: .day, value: 1, to: pair.0.day) == pair.1.day
        }
        #expect(consecutive)
        #expect(source.isDemo)
    }

    @Test("Never more than 30 days")
    func cappedAtThirty() {
        #expect(source.metrics(endingOn: referenceDate, days: 90, calendar: utc).count == 30)
        #expect(source.metrics(endingOn: referenceDate, days: 7, calendar: utc).count == 7)
    }

    @Test("Same seed → same values; another seed → other values")
    func deterministic() {
        let first = source.metrics(endingOn: referenceDate, calendar: utc)
        let second = DemoHealthDataSource().metrics(endingOn: referenceDate, calendar: utc)
        let other = DemoHealthDataSource(seed: 42).metrics(endingOn: referenceDate, calendar: utc)
        #expect(first == second)
        #expect(first != other)
        #expect(source.sampleCheckIns(endingOn: referenceDate, calendar: utc)
            == DemoHealthDataSource().sampleCheckIns(endingOn: referenceDate, calendar: utc))
    }

    @Test("Values are plausible")
    func plausible() {
        for metrics in source.metrics(endingOn: referenceDate, calendar: utc) {
            #expect((5 * hour...9 * hour).contains(metrics.sleepDuration ?? -1))
            #expect((50...70).contains(metrics.restingHeartRate ?? -1))
            #expect((0...13_000).contains(metrics.steps ?? -1))
        }
    }

    @Test("Today has a complete score that matches the mock-ups’ inputs")
    func todayScore() throws {
        let history = source.metrics(endingOn: referenceDate, calendar: utc)
        let score = try #require(ScoreEngine.score(for: referenceDate, history: history, goals: .standard, calendar: utc))
        #expect(!score.isPartial)
        #expect(score.factor(.sleep)?.points == 32)
        #expect(score.factor(.steps)?.points == 26)
        #expect((60...90).contains(score.value))
    }

    @Test("Sample check-ins: past days only, valid ratings")
    func sampleCheckIns() {
        let checkIns = source.sampleCheckIns(endingOn: referenceDate, calendar: utc)
        #expect(!checkIns.isEmpty)
        #expect(checkIns.count < 30)
        #expect(checkIns.allSatisfy { $0.day < day(0) && $0.day >= day(-29) })
        #expect(checkIns.allSatisfy { CheckIn.ratingRange.contains($0.energy) && CheckIn.ratingRange.contains($0.mood) })
        #expect(Set(checkIns.map(\.id)).count == checkIns.count)
    }
}
