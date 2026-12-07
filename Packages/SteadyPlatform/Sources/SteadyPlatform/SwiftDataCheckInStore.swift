#if canImport(SwiftData)
import Foundation
import SteadyCore
import SwiftData

/// SwiftData row for a check-in. One row per day.
@Model
public final class CheckInRecord {
    @Attribute(.unique) public var day: Date
    public var identifier: UUID
    public var energy: Int
    public var mood: Int
    public var note: String
    public var updatedAt: Date

    public init(_ checkIn: CheckIn) {
        day = checkIn.day
        identifier = checkIn.id
        energy = checkIn.energy
        mood = checkIn.mood
        note = checkIn.note
        updatedAt = checkIn.updatedAt
    }

    func update(from checkIn: CheckIn) {
        identifier = checkIn.id
        energy = checkIn.energy
        mood = checkIn.mood
        note = checkIn.note
        updatedAt = checkIn.updatedAt
    }

    var checkIn: CheckIn {
        CheckIn(id: identifier, day: day, energy: energy, mood: mood, note: note, updatedAt: updatedAt)
    }
}

/// `CheckInStore` adapter backed by SwiftData, on the main context.
@MainActor
public final class SwiftDataCheckInStore: CheckInStore {
    /// Kept on purpose: a `ModelContext` does not keep its container alive. If the container is
    /// released (for example created in a local variable at launch), the next fetch or save hits a
    /// SwiftData runtime trap (SIGTRAP), which is what killed the app on launch in demo mode.
    private let container: ModelContainer
    private let context: ModelContext

    public init(container: ModelContainer) {
        self.container = container
        context = container.mainContext
    }

    /// Container for check-ins. `inMemory` is for previews and tests.
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: CheckInRecord.self, configurations: configuration)
    }

    public func checkIns(from start: Date, through end: Date) throws -> [CheckIn] {
        let descriptor = FetchDescriptor<CheckInRecord>(
            predicate: #Predicate<CheckInRecord> { $0.day >= start && $0.day <= end },
            sortBy: [SortDescriptor(\.day)]
        )
        return try context.fetch(descriptor).map(\.checkIn)
    }

    public func checkIn(on day: Date) throws -> CheckIn? {
        try record(on: day)?.checkIn
    }

    public func save(_ checkIn: CheckIn) throws {
        if let existing = try record(on: checkIn.day) {
            existing.update(from: checkIn)
        } else {
            context.insert(CheckInRecord(checkIn))
        }
        try context.save()
    }

    public func deleteAll() throws {
        try context.delete(model: CheckInRecord.self)
        try context.save()
    }

    private func record(on day: Date) throws -> CheckInRecord? {
        var descriptor = FetchDescriptor<CheckInRecord>(predicate: #Predicate<CheckInRecord> { $0.day == day })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
#endif
