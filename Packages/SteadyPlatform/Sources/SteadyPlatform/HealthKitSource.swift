#if canImport(HealthKit)
import Foundation
@preconcurrency import HealthKit
import SteadyCore

/// `HealthDataSource` adapter backed by HealthKit. **Read-only**: it never asks for write access.
///
/// `@unchecked Sendable`: the only stored property is an `HKHealthStore`, which Apple documents
/// as thread-safe; the class has no mutable state of its own.
public final class HealthKitSource: HealthDataSource, @unchecked Sendable {
    private let store: HKHealthStore

    public init(store: HKHealthStore = HKHealthStore()) {
        self.store = store
    }

    public var isDemo: Bool { false }

    public static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private static var readTypes: Set<HKObjectType> {
        [
            HKCategoryType(.sleepAnalysis),
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.stepCount),
        ]
    }

    public func requestAuthorization() async throws {
        guard Self.isAvailable else { throw HealthDataError.unavailable }
        do {
            try await store.requestAuthorization(toShare: [], read: Self.readTypes)
        } catch {
            throw HealthDataError.authorizationFailed
        }
    }

    public func dailyMetrics(endingOn day: Date, days: Int, calendar: Calendar) async throws -> [DailyMetrics] {
        guard Self.isAvailable else { throw HealthDataError.unavailable }
        let lastDay = calendar.startOfDay(for: day)
        guard days > 0,
              let firstDay = calendar.date(byAdding: .day, value: -(days - 1), to: lastDay),
              let end = calendar.date(byAdding: .day, value: 1, to: lastDay) else { return [] }

        do {
            async let sleep = sleepByNight(from: firstDay, to: end, calendar: calendar)
            async let heart = dailyStatistics(.restingHeartRate, options: .discreteAverage,
                                              unit: HKUnit.count().unitDivided(by: .minute()),
                                              from: firstDay, to: end, calendar: calendar)
            async let steps = dailyStatistics(.stepCount, options: .cumulativeSum, unit: .count(),
                                              from: firstDay, to: end, calendar: calendar)
            let (sleepByDay, heartByDay, stepsByDay) = try await (sleep, heart, steps)

            return TrendMath.days(endingOn: lastDay, count: days, calendar: calendar).compactMap { date in
                let metrics = DailyMetrics(
                    day: date,
                    sleepDuration: sleepByDay[date],
                    restingHeartRate: heartByDay[date],
                    steps: stepsByDay[date].map { Int($0.rounded()) }
                )
                return metrics.hasAnyValue ? metrics : nil
            }
        } catch {
            throw HealthDataError.queryFailed
        }
    }

    // MARK: Queries

    /// Asleep time per night (all “asleep” stages, overlaps between sources counted once).
    private func sleepByNight(from start: Date, to end: Date, calendar: Calendar) async throws -> [Date: TimeInterval] {
        // Start 6 h early so that a night beginning the evening before the first day is complete.
        let predicate = HKQuery.predicateForSamples(withStart: start.addingTimeInterval(-SleepMath.nightShift), end: end)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = try await descriptor.result(for: store)
        let asleepValues = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        let intervals = samples
            .filter { asleepValues.contains($0.value) }
            .map { DateInterval(start: $0.startDate, end: max($0.startDate, $0.endDate)) }
        return SleepMath.nightlyTotals(intervals, calendar: calendar)
    }

    /// One value per day (sum or average), keyed by start of day.
    private func dailyStatistics(
        _ identifier: HKQuantityTypeIdentifier,
        options: HKStatisticsOptions,
        unit: HKUnit,
        from start: Date,
        to end: Date,
        calendar: Calendar
    ) async throws -> [Date: Double] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(identifier), predicate: predicate),
            options: options,
            anchorDate: start,
            intervalComponents: DateComponents(day: 1)
        )
        let collection = try await descriptor.result(for: store)
        var values: [Date: Double] = [:]
        for statistics in collection.statistics() {
            let quantity = options.contains(.cumulativeSum) ? statistics.sumQuantity() : statistics.averageQuantity()
            if let quantity {
                values[calendar.startOfDay(for: statistics.startDate)] = quantity.doubleValue(for: unit)
            }
        }
        return values
    }
}
#endif
