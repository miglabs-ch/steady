#if canImport(WatchConnectivity)
import Foundation
import Observation
import SteadyCore
@preconcurrency import WatchConnectivity

/// Minimal iPhone ↔ Apple Watch link.
/// - iPhone → watch: the latest `WatchPayload`, as application context (only the last one matters).
/// - Watch → iPhone: check-ins, as queued user info (delivered even if the iPhone app is not running).
@MainActor
@Observable
public final class WatchSync: NSObject {
    nonisolated private static let payloadKey = "payload"
    nonisolated private static let checkInKey = "checkIn"

    /// Called on the iPhone when the watch sends a check-in.
    public var onCheckIn: ((CheckIn) -> Void)?
    /// Called on the watch when the iPhone sends a new payload.
    public var onPayload: ((WatchPayload) -> Void)?

    /// Last payload received (watch side).
    public private(set) var lastPayload: WatchPayload?

    private let session: WCSession?

    public init(session: WCSession? = WCSession.isSupported() ? WCSession.default : nil) {
        self.session = session
        super.init()
    }

    /// Activates the session. Call once at launch.
    public func activate() {
        guard let session else { return }
        session.delegate = self
        session.activate()
    }

    /// iPhone side: publishes today’s snapshot for the watch.
    public func send(_ payload: WatchPayload) {
        guard let session, session.activationState == .activated, let data = try? payload.encoded() else { return }
        #if os(iOS)
        guard session.isPaired, session.isWatchAppInstalled else { return }
        #endif
        try? session.updateApplicationContext([Self.payloadKey: data])
    }

    /// Watch side: sends a check-in to the iPhone.
    public func send(_ checkIn: CheckIn) {
        guard let session, let data = try? checkIn.encoded() else { return }
        session.transferUserInfo([Self.checkInKey: data])
    }

    private func receive(payloadData data: Data) {
        guard let payload = try? WatchPayload.decoded(from: data) else { return }
        lastPayload = payload
        onPayload?(payload)
    }

    private func receive(checkInData data: Data) {
        guard let checkIn = try? CheckIn.decoded(from: data) else { return }
        onCheckIn?(checkIn)
    }
}

extension WatchSync: WCSessionDelegate {
    // Delegate callbacks arrive on a background queue: extract Sendable `Data`, then hop to the main actor.

    nonisolated public func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated,
              let data = session.receivedApplicationContext[Self.payloadKey] as? Data else { return }
        Task { @MainActor in self.receive(payloadData: data) }
    }

    nonisolated public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext[Self.payloadKey] as? Data else { return }
        Task { @MainActor in self.receive(payloadData: data) }
    }

    nonisolated public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let data = userInfo[Self.checkInKey] as? Data else { return }
        Task { @MainActor in self.receive(checkInData: data) }
    }

    #if os(iOS)
    nonisolated public func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated public func sessionDidDeactivate(_ session: WCSession) {
        // Re-activate to support switching to another paired watch.
        session.activate()
    }
    #endif
}
#endif
