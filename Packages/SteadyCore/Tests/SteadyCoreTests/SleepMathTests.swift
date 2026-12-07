import Foundation
import Testing
@testable import SteadyCore

@Suite("SleepMath")
struct SleepMathTests {
    private func interval(_ start: Double, _ end: Double, on base: Date = day(0)) -> DateInterval {
        DateInterval(start: base.addingTimeInterval(start * hour), end: base.addingTimeInterval(end * hour))
    }

    @Test("Overlapping samples from two sources are counted once")
    func overlaps() {
        let total = SleepMath.mergedDuration([interval(0, 3), interval(2, 5), interval(6, 7)])
        #expect(total == 6 * hour)
    }

    @Test("Adjacent and contained samples")
    func adjacentAndContained() {
        #expect(SleepMath.mergedDuration([interval(0, 2), interval(2, 4)]) == 4 * hour)
        #expect(SleepMath.mergedDuration([interval(0, 8), interval(1, 2)]) == 8 * hour)
        #expect(SleepMath.mergedDuration([]) == 0)
    }

    @Test("A night that starts before midnight belongs to the next morning")
    func nightAssignment() {
        let evening = interval(-1.5, -0.5) // 22:30–23:30 the day before
        let morning = interval(0, 6.5)     // 00:00–06:30
        let nap = interval(14, 14.5)       // 14:00–14:30
        let totals = SleepMath.nightlyTotals([evening, morning, nap], calendar: utc)
        #expect(totals[day(0)] == 7.5 * hour)
        #expect(totals.count == 1)
    }
}
