import Foundation
import SteadyCore

/// Display formats. Always through `FormatStyle` and the device locale, never by hand.
public enum SteadyFormat {
    /// « 6 h 24 » / “6h 24m”.
    public static func duration(_ seconds: TimeInterval) -> String {
        Duration.seconds(Int64(seconds.rounded()))
            .formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    /// Long form for VoiceOver: « 6 heures 24 minutes ».
    public static func spokenDuration(_ seconds: TimeInterval) -> String {
        Duration.seconds(Int64(seconds.rounded()))
            .formatted(.units(allowed: [.hours, .minutes], width: .wide))
    }

    /// « 62 bpm ».
    public static func bpm(_ value: Double) -> String {
        let bpm = Int(value.rounded())
        return String(localized: "\(bpm) bpm")
    }

    /// « 6 840 ».
    public static func number(_ value: Int) -> String {
        value.formatted()
    }

    /// « 80 % », capped at 999 %.
    public static func percent(_ ratio: Double) -> String {
        min(ratio, 9.99).formatted(.percent.precision(.fractionLength(0)))
    }

    /// Value of a factor: « 6 h 24 », « 62 bpm », « 6 840 ».
    public static func value(of factor: Factor) -> String {
        switch factor.detail {
        case let .sleep(seconds, _): Self.duration(seconds)
        case let .restingHeartRate(rate, _): Self.bpm(rate)
        case let .steps(count, _): Self.number(count)
        }
    }

    /// Day and date: « 07.12.2026 ».
    public static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year())
    }

    /// « 08:15 ».
    public static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute())
    }

    /// « Lundi 07.12.2026 ».
    public static func weekdayAndDate(_ date: Date) -> String {
        let weekday = date.formatted(.dateTime.weekday(.wide))
        return weekday.prefix(1).uppercased() + weekday.dropFirst() + " " + shortDate(date)
    }
}
