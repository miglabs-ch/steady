import Foundation
import SteadyCore

/// Last `WatchPayload`, shared between the watch app and its complication through an app group.
public struct SharedSnapshotStore: Sendable {
    public static let appGroup = "group.com.example.steady"
    private static let key = "latestPayload"

    private let suiteName: String?

    /// `suiteName == nil` uses the standard defaults (previews, tests).
    public init(suiteName: String? = SharedSnapshotStore.appGroup) {
        self.suiteName = suiteName
    }

    private var defaults: UserDefaults {
        suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }

    public func load() -> WatchPayload? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        return try? WatchPayload.decoded(from: data)
    }

    public func save(_ payload: WatchPayload) {
        guard let data = try? payload.encoded() else { return }
        defaults.set(data, forKey: Self.key)
    }

    public func clear() {
        defaults.removeObject(forKey: Self.key)
    }
}
