import Foundation

/// UTC Gregorian calendar, so that tests do not depend on the machine time zone.
let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
    return calendar
}()

/// 7 December 2026, 09:30 UTC.
let referenceDate = Date(timeIntervalSince1970: 1_796_635_800)

func day(_ offset: Int, from date: Date = referenceDate) -> Date {
    let start = utc.startOfDay(for: date)
    return utc.date(byAdding: .day, value: offset, to: start) ?? start
}

let hour: TimeInterval = 3600
