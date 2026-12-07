import Foundation

/// Daily energy and mood check-in (1 to 5) with an optional short note. Not part of the score.
/// There is at most one check-in per day: saving again on the same day replaces it.
public struct CheckIn: Codable, Sendable, Hashable, Identifiable {
    public static let ratingRange = 1...5
    public static let noteLimit = 140

    public let id: UUID
    /// Start of the day the check-in belongs to.
    public var day: Date
    /// Energy, from 1 (very low) to 5 (very good).
    public var energy: Int {
        didSet { energy = Self.clampRating(energy) }
    }
    /// Mood, from 1 (very bad) to 5 (very good).
    public var mood: Int {
        didSet { mood = Self.clampRating(mood) }
    }
    /// Optional note, at most 140 characters.
    public var note: String {
        didSet { note = Self.limitNote(note) }
    }
    public var updatedAt: Date

    public init(id: UUID = UUID(), day: Date, energy: Int, mood: Int, note: String = "", updatedAt: Date) {
        self.id = id
        self.day = day
        self.energy = Self.clampRating(energy)
        self.mood = Self.clampRating(mood)
        self.note = Self.limitNote(note)
        self.updatedAt = updatedAt
    }

    public static func clampRating(_ value: Int) -> Int {
        value.clamped(to: ratingRange)
    }

    public static func limitNote(_ text: String) -> String {
        String(text.prefix(noteLimit))
    }
}
