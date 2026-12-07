import Foundation
import Testing
@testable import SteadyCore

@Suite("ScoreEngine")
struct ScoreEngineTests {
    private let baseline60 = [59.0, 60, 61, 60, 60]

    @Test("Design example: 6 h 24, 62 bpm vs 60, 6 840 steps → 82")
    func designExample() throws {
        let input = ScoreInput(sleepDuration: 6.4 * hour, restingHeartRate: 62,
                               restingHeartRateHistory: baseline60, yesterdaySteps: 6_840)
        let score = try #require(ScoreEngine.score(input))
        #expect(score.factor(.sleep)?.points == 32)
        #expect(score.factor(.restingHeartRate)?.points == 24)
        #expect(score.factor(.steps)?.points == 26)
        #expect(score.value == 82)
        #expect(!score.isPartial)
        #expect(score.band == .strong)
    }

    @Test("Score equals the sum of the factor contributions")
    func sumOfFactorsEqualsScore() throws {
        let input = ScoreInput(sleepDuration: 7 * hour, restingHeartRate: 58,
                               restingHeartRateHistory: baseline60, yesterdaySteps: 12_000)
        let score = try #require(ScoreEngine.score(input))
        #expect(score.factors.map(\.contribution).reduce(0, +) == score.value)
        #expect(score.factors.map(\.points) == score.factors.map(\.contribution))
        #expect(score.factors.map(\.kind) == FactorKind.allCases)
    }

    @Test("Missing sleep gives a partial score rescaled on 100: (24 + 26) ÷ 60 → 83")
    func partialScoreWithoutSleep() throws {
        let input = ScoreInput(sleepDuration: nil, restingHeartRate: 62,
                               restingHeartRateHistory: baseline60, yesterdaySteps: 6_840)
        let score = try #require(ScoreEngine.score(input))
        #expect(score.isPartial)
        #expect(score.missing == [.sleep])
        #expect(score.value == 83)
        #expect(score.factors.map(\.kind) == [.restingHeartRate, .steps])
        #expect(score.factors.map(\.points) == [24, 26])
        #expect(score.factors.map(\.contribution).reduce(0, +) == 83)
    }

    @Test("Resting heart rate is missing until 3 days of history")
    func restingHeartRateNeedsBaseline() throws {
        let input = ScoreInput(sleepDuration: 8 * hour, restingHeartRate: 55,
                               restingHeartRateHistory: [60, 61], yesterdaySteps: 8_000)
        let score = try #require(ScoreEngine.score(input))
        #expect(score.missing == [.restingHeartRate])
        #expect(score.value == 100)
        #expect(ScoreEngine.restingHeartRateBaseline([60, 61, 62]) == 61)
    }

    @Test("Baseline only uses the last 14 days")
    func baselineWindow() {
        let history = Array(repeating: 80.0, count: 5) + Array(repeating: 60.0, count: 14)
        #expect(ScoreEngine.restingHeartRateBaseline(history) == 60)
    }

    @Test("No factor at all → no score")
    func noFactor() {
        let input = ScoreInput(sleepDuration: nil, restingHeartRate: nil, restingHeartRateHistory: [], yesterdaySteps: nil)
        #expect(ScoreEngine.score(input) == nil)
    }

    @Test("A zero-length night counts as missing")
    func zeroSleepIsMissing() throws {
        let input = ScoreInput(sleepDuration: 0, restingHeartRate: nil, restingHeartRateHistory: [], yesterdaySteps: 4_000)
        let score = try #require(ScoreEngine.score(input))
        #expect(score.missing == [.sleep, .restingHeartRate])
        #expect(score.value == 50)
    }

    @Test(arguments: [
        (0.0, 0), (4.0, 20), (6.4, 32), (8.0, 40), (11.0, 40),
    ])
    func sleepPoints(hours: Double, expected: Int) {
        #expect(ScoreEngine.sleepPoints(duration: hours * hour, goal: 8 * hour) == expected)
    }

    @Test(arguments: [
        (55.0, 30), (60.0, 30), (61.0, 27), (62.0, 24), (65.0, 15), (70.0, 0), (90.0, 0),
    ])
    func restingHeartRatePoints(bpm: Double, expected: Int) {
        #expect(ScoreEngine.restingHeartRatePoints(bpm: bpm, baseline: 60) == expected)
    }

    @Test(arguments: [
        (0, 0), (4_000, 15), (6_840, 26), (8_000, 30), (25_000, 30),
    ])
    func stepsPoints(steps: Int, expected: Int) {
        #expect(ScoreEngine.stepsPoints(steps: steps, goal: 8_000) == expected)
    }

    @Test("Goals change the score")
    func goalsAreUsed() throws {
        let goals = Goals(sleep: 7 * hour, steps: 6_000)
        let input = ScoreInput(sleepDuration: 7 * hour, restingHeartRate: nil,
                               restingHeartRateHistory: [], yesterdaySteps: 6_000, goals: goals)
        let score = try #require(ScoreEngine.score(input))
        #expect(score.factor(.sleep)?.points == 40)
        #expect(score.factor(.steps)?.points == 30)
    }

    @Test("Goals are clamped to the Settings ranges")
    func goalsClamped() {
        var goals = Goals(sleep: 2 * hour, steps: 50_000)
        #expect(goals.sleep == 6 * hour)
        #expect(goals.steps == 20_000)
        goals.steps = 10
        #expect(goals.steps == 2_000)
    }

    @Test(arguments: [
        (0, ScoreBand.easy), (39, ScoreBand.easy), (40, ScoreBand.steady),
        (69, ScoreBand.steady), (70, ScoreBand.strong), (100, ScoreBand.strong),
    ])
    func bands(score: Int, band: ScoreBand) {
        #expect(ScoreBand(score: score) == band)
    }

    @Test("Contributions always add up to the score, for any combination")
    func invariantOverManyInputs() throws {
        var checked = 0
        for sleepHours in stride(from: 0.0, through: 10, by: 0.7) {
            for bpm in stride(from: 52.0, through: 75, by: 2.3) {
                for steps in stride(from: 0, through: 14_000, by: 1_300) {
                    for mask in 1..<8 {
                        let input = ScoreInput(
                            sleepDuration: mask & 1 != 0 ? sleepHours * hour : nil,
                            restingHeartRate: mask & 2 != 0 ? bpm : nil,
                            restingHeartRateHistory: baseline60,
                            yesterdaySteps: mask & 4 != 0 ? steps : nil
                        )
                        guard let score = ScoreEngine.score(input) else { continue }
                        #expect((0...100).contains(score.value))
                        #expect(score.factors.map(\.contribution).reduce(0, +) == score.value)
                        #expect(score.factors.allSatisfy { (0...$0.maxPoints).contains($0.points) })
                        checked += 1
                    }
                }
            }
        }
        #expect(checked > 1_000)
    }

    @Test("Rescale uses the largest remainder")
    func rescaleLargestRemainder() {
        // 13/60 × 100 = 21.67 twice → 43.33 → 43; floors 21 + 21 = 42, the remainder goes to the first.
        let result = ScoreEngine.rescale(points: [13, 13], maxPoints: [30, 30])
        #expect(result.value == 43)
        #expect(result.contributions == [22, 21])
        // 17/60 × 100 = 28.33 and 29/60 × 100 = 48.33 → 76.67 → 77; floors 28 + 48 = 76.
        let other = ScoreEngine.rescale(points: [17, 29], maxPoints: [30, 30])
        #expect(other.value == 77)
        #expect(other.contributions.reduce(0, +) == 77)
    }

    @Test("Score from history uses today’s sleep and heart rate, and yesterday’s steps")
    func scoreFromHistory() throws {
        var history: [DailyMetrics] = (2...5).map { DailyMetrics(day: day(-$0), restingHeartRate: 60) }
        history.append(DailyMetrics(day: day(-1), restingHeartRate: 60, steps: 6_840))
        history.append(DailyMetrics(day: day(0), sleepDuration: 6.4 * hour, restingHeartRate: 62, steps: 1_200))

        let score = try #require(ScoreEngine.score(for: referenceDate, history: history, goals: .standard, calendar: utc))
        #expect(score.value == 82)
        if case let .steps(count, _) = score.factor(.steps)?.detail {
            #expect(count == 6_840)
        } else {
            Issue.record("Steps detail missing")
        }
    }

    @Test("Goal ratio is reported for sleep and steps")
    func goalRatio() throws {
        let input = ScoreInput(sleepDuration: 6.4 * hour, restingHeartRate: nil,
                               restingHeartRateHistory: [], yesterdaySteps: 6_840)
        let score = try #require(ScoreEngine.score(input))
        #expect(abs((score.factor(.sleep)?.goalRatio ?? 0) - 0.8) < 0.0001)
        #expect(abs((score.factor(.steps)?.goalRatio ?? 0) - 0.855) < 0.0001)
    }
}
