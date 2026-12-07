import Foundation

/// Helpers to turn raw sleep intervals (possibly overlapping, from several sources) into nightly totals.
public enum SleepMath {
    /// A sleep interval belongs to the night of the day of `end + 6 h`:
    /// anything that ends after 18:00 counts for the next morning.
    public static let nightShift: TimeInterval = 6 * 3600

    /// Total time covered by the intervals, overlaps counted once.
    public static func mergedDuration(_ intervals: [DateInterval]) -> TimeInterval {
        let sorted = intervals.sorted { $0.start < $1.start }
        var total: TimeInterval = 0
        var current: DateInterval?
        for interval in sorted {
            guard let open = current else {
                current = interval
                continue
            }
            if interval.start <= open.end {
                current = DateInterval(start: open.start, end: max(open.end, interval.end))
            } else {
                total += open.duration
                current = interval
            }
        }
        if let open = current { total += open.duration }
        return total
    }

    /// Asleep time per night, keyed by the start of the day the night ends on.
    public static func nightlyTotals(_ intervals: [DateInterval], calendar: Calendar) -> [Date: TimeInterval] {
        var grouped: [Date: [DateInterval]] = [:]
        for interval in intervals {
            let night = calendar.startOfDay(for: interval.end.addingTimeInterval(nightShift))
            // Daytime naps (starting after noon) are not part of the night.
            guard interval.start < night.addingTimeInterval(12 * 3600) else { continue }
            grouped[night, default: []].append(interval)
        }
        return grouped.mapValues(mergedDuration)
    }
}
