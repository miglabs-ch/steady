import Foundation
import Testing
@testable import SteadyCore

@Suite("CheckIn")
struct CheckInTests {
    @Test("Ratings are clamped to 1…5")
    func ratingsClamped() {
        var checkIn = CheckIn(day: day(0), energy: 9, mood: 0, updatedAt: referenceDate)
        #expect(checkIn.energy == 5)
        #expect(checkIn.mood == 1)
        checkIn.energy = -3
        #expect(checkIn.energy == 1)
    }

    @Test("Note is limited to 140 characters")
    func noteLimited() {
        let long = String(repeating: "é", count: 200)
        var checkIn = CheckIn(day: day(0), energy: 3, mood: 3, note: long, updatedAt: referenceDate)
        #expect(checkIn.note.count == 140)
        checkIn.note = long
        #expect(checkIn.note.count == 140)
    }

    @Test("Check-in round-trips through JSON")
    func codable() throws {
        let checkIn = CheckIn(day: day(0), energy: 4, mood: 2, note: "Bien dormi", updatedAt: referenceDate)
        #expect(try CheckIn.decoded(from: checkIn.encoded()) == checkIn)
    }
}

@Suite("InMemoryCheckInStore")
@MainActor
struct InMemoryCheckInStoreTests {
    @Test("One check-in per day: saving again replaces it")
    func upsertPerDay() throws {
        let store = InMemoryCheckInStore()
        try store.save(CheckIn(day: day(0), energy: 2, mood: 2, updatedAt: referenceDate))
        try store.save(CheckIn(day: day(0), energy: 5, mood: 4, updatedAt: referenceDate))
        let all = try store.checkIns(from: day(-30), through: day(0))
        #expect(all.count == 1)
        #expect(try store.checkIn(on: day(0))?.energy == 5)
    }

    @Test("Range query is inclusive and sorted")
    func rangeQuery() throws {
        let store = InMemoryCheckInStore((0..<10).map {
            CheckIn(day: day(-$0), energy: 3, mood: 3, updatedAt: referenceDate)
        })
        let lastWeek = try store.checkIns(from: day(-6), through: day(0))
        #expect(lastWeek.count == 7)
        #expect(lastWeek.first?.day == day(-6))
        #expect(lastWeek.last?.day == day(0))
    }

    @Test("Delete all empties the store")
    func deleteAll() throws {
        let store = InMemoryCheckInStore([CheckIn(day: day(0), energy: 3, mood: 3, updatedAt: referenceDate)])
        try store.deleteAll()
        #expect(try store.checkIn(on: day(0)) == nil)
    }
}
