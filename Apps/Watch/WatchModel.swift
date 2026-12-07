import Foundation
import Observation
import SteadyCore
import SteadyPlatform
import WidgetKit

/// Watch state: the last payload received from the iPhone, and check-ins sent back.
@MainActor
@Observable
final class WatchModel {
    private let sync: WatchSync
    private let snapshots: SharedSnapshotStore
    private let calendar: Calendar

    private(set) var payload: WatchPayload?

    /// `initialPayload` replaces the stored snapshot at launch (debug screenshot mode).
    init(sync: WatchSync, snapshots: SharedSnapshotStore, calendar: Calendar = .autoupdatingCurrent,
         initialPayload: WatchPayload? = nil) {
        self.sync = sync
        self.snapshots = snapshots
        self.calendar = calendar
        payload = initialPayload ?? snapshots.load()
        sync.onPayload = { [weak self] payload in
            self?.receive(payload)
        }
        sync.activate()
    }

    /// Today’s payload only: an old score is not shown as today’s.
    var todayPayload: WatchPayload? {
        guard let payload, calendar.isDateInToday(payload.day) else { return nil }
        return payload
    }

    var todayCheckIn: CheckIn? { todayPayload?.checkIn }

    func saveCheckIn(energy: Int, mood: Int) {
        let now = Date()
        let day = calendar.startOfDay(for: now)
        let checkIn = CheckIn(id: todayCheckIn?.id ?? UUID(), day: day, energy: energy, mood: mood,
                              note: todayCheckIn?.note ?? "", updatedAt: now)
        sync.send(checkIn)
        // Optimistic local update until the iPhone sends the next payload.
        var updated = payload ?? WatchPayload(day: day, status: .noData, score: nil, checkIn: nil,
                                              isDemo: false, generatedAt: now)
        if !calendar.isDate(updated.day, inSameDayAs: day) {
            updated = WatchPayload(day: day, status: .noData, score: nil, checkIn: nil, isDemo: false, generatedAt: now)
        }
        updated.checkIn = checkIn
        receive(updated)
    }

    private func receive(_ payload: WatchPayload) {
        self.payload = payload
        snapshots.save(payload)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
