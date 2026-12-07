import Foundation

/// Made-up, deterministic health data: 30 days ending on the requested day.
/// Same seed → same values. Values depend only on the seed and on the distance to the requested day,
/// so the demo always looks the same, whatever the date.
public struct DemoHealthDataSource: HealthDataSource {
    public static let defaultSeed: UInt64 = 0x57EA_D1DE_A5EE_D001
    public static let dayCount = 30

    /// Today’s values, chosen to match the design mock-ups (6 h 24 of sleep, 62 bpm, 6 840 steps yesterday).
    static let todaySleep: TimeInterval = 6 * 3600 + 24 * 60
    static let todayRestingHeartRate: Double = 62
    static let yesterdaySteps = 6_840

    public let seed: UInt64

    public init(seed: UInt64 = DemoHealthDataSource.defaultSeed) {
        self.seed = seed
    }

    public var isDemo: Bool { true }

    public func requestAuthorization() async throws {}

    public func dailyMetrics(endingOn day: Date, days: Int, calendar: Calendar) async throws -> [DailyMetrics] {
        metrics(endingOn: day, days: days, calendar: calendar)
    }

    /// Synchronous version, for previews and tests.
    public func metrics(endingOn day: Date, days: Int = DemoHealthDataSource.dayCount, calendar: Calendar) -> [DailyMetrics] {
        let today = calendar.startOfDay(for: day)
        let count = min(max(days, 0), Self.dayCount)
        return (0..<count).reversed().compactMap { offset -> DailyMetrics? in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return metrics(offset: offset, day: date)
        }
    }

    /// Sample check-ins for past days (not today), so that Trends has something to show in demo mode.
    public func sampleCheckIns(endingOn day: Date, days: Int = DemoHealthDataSource.dayCount, calendar: Calendar) -> [CheckIn] {
        let today = calendar.startOfDay(for: day)
        let count = min(max(days, 0), Self.dayCount)
        return (1..<max(count, 1)).reversed().compactMap { offset -> CheckIn? in
            var random = SeededGenerator(seed: seed, stream: 2, offset: offset)
            guard random.int(in: 0...9) < 8,
                  let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return CheckIn(
                id: random.uuid(),
                day: date,
                energy: random.int(in: 2...5),
                mood: random.int(in: 2...5),
                updatedAt: date.addingTimeInterval(8 * 3600 + Double(random.int(in: 0...90)) * 60)
            )
        }
    }

    private func metrics(offset: Int, day: Date) -> DailyMetrics {
        var random = SeededGenerator(seed: seed, stream: 1, offset: offset)
        var sleep = TimeInterval(random.int(in: 330...510) * 60)
        var restingHeartRate = Double(random.int(in: 56...64))
        var steps = random.int(in: 35...125) * 100 + random.int(in: 0...99)

        switch offset {
        case 0:
            sleep = Self.todaySleep
            restingHeartRate = Self.todayRestingHeartRate
            steps = steps / 3 // the day is not over yet
        case 1:
            steps = Self.yesterdaySteps
        default:
            break
        }
        return DailyMetrics(day: day, sleepDuration: sleep, restingHeartRate: restingHeartRate, steps: steps)
    }
}

/// SplitMix64: tiny, fast and fully deterministic on every platform.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    /// One independent stream per (seed, stream, day offset).
    init(seed: UInt64, stream: UInt64, offset: Int) {
        state = seed ^ (stream &* 0xD1B5_4A32_D192_ED03) ^ (UInt64(truncatingIfNeeded: offset) &* 0x9E37_79B9_7F4A_7C15)
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    /// Uniform-enough integer in `range` (modulo bias is irrelevant for demo data).
    mutating func int(in range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.count))
    }

    mutating func uuid() -> UUID {
        let high = next(), low = next()
        let bytes = (0..<8).map { UInt8(truncatingIfNeeded: high >> (8 * $0)) }
            + (0..<8).map { UInt8(truncatingIfNeeded: low >> (8 * $0)) }
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
