import Foundation
import HairpinKit
import Observation
import WatchConnectivity

/// Bidirectional WatchConnectivity bridge on Apple Watch.
/// Syncs preferences and track best records with the iPhone Companion app.
@MainActor
@Observable
final class WatchSyncManager: NSObject, WCSessionDelegate, RemoteControlTransport {
    private(set) var isReachable: Bool = false
    private(set) var isCompanionInstalled: Bool = false
    private(set) var lastSyncedAt: Date?

    var isRemoteReachable: Bool { isReachable }

    private var onReceivePayload: (@MainActor (CompanionSyncPayload) -> Void)?
    private var onReceivePing: (@MainActor () -> Void)?
    private var onReceiveRemoteCommand: (@MainActor (RemoteControlCommand) -> Void)?
    private var isActivated: Bool = false

    func activate(
        onReceivePayload: @escaping @MainActor (CompanionSyncPayload) -> Void,
        onReceivePing: (@MainActor () -> Void)? = nil
    ) {
        self.onReceivePayload = onReceivePayload
        self.onReceivePing = onReceivePing
        guard !isActivated, WCSession.isSupported() else { return }
        isActivated = true
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func setRemoteCommandHandler(_ handler: (@MainActor (RemoteControlCommand) -> Void)?) {
        self.onReceiveRemoteCommand = handler
    }

    func sendControlPacket(_ packet: RemoteControlPacket) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        session.sendMessageData(packet.encodeBinary(), replyHandler: nil, errorHandler: nil)
    }

    func sendRemoteCommand(_ command: RemoteControlCommand) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated,
              session.isReachable,
              let message = command.encodeToMessage() else { return }
        session.sendMessage(message, replyHandler: nil, errorHandler: nil)
    }

    func push(_ payload: CompanionSyncPayload) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated,
              let context = payload.encodeToContext() else { return }

        try? session.updateApplicationContext(context)
        if session.isReachable {
            session.sendMessage(context, replyHandler: nil, errorHandler: nil)
        }
        lastSyncedAt = .now
    }

    private func handleIncoming(_ payload: CompanionSyncPayload) {
        lastSyncedAt = .now
        onReceivePayload?(payload)
    }

    private func updateSessionFlags(reachable: Bool, companionInstalled: Bool) {
        isReachable = reachable
        isCompanionInstalled = companionInstalled
    }

    // MARK: - WCSessionDelegate

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        let reachable = session.isReachable
        let installed = session.isCompanionAppInstalled
        let payload = activationState == .activated
            ? CompanionSyncPayload.decode(fromContext: session.receivedApplicationContext)
            : nil

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.updateSessionFlags(reachable: reachable, companionInstalled: installed)
            if let payload {
                self.handleIncoming(payload)
            }
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        let installed = session.isCompanionAppInstalled
        Task { @MainActor [weak self] in
            self?.updateSessionFlags(reachable: reachable, companionInstalled: installed)
        }
    }

    nonisolated func sessionCompanionAppInstalledDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        let installed = session.isCompanionAppInstalled
        Task { @MainActor [weak self] in
            self?.updateSessionFlags(reachable: reachable, companionInstalled: installed)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let payload = CompanionSyncPayload.decode(fromContext: applicationContext) else { return }
        Task { @MainActor [weak self] in
            self?.handleIncoming(payload)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        if CompanionSyncPayload.isPingMessage(message) {
            Task { @MainActor [weak self] in
                self?.onReceivePing?()
            }
        }
        if let command = RemoteControlCommand.decode(fromMessage: message) {
            Task { @MainActor [weak self] in
                self?.onReceiveRemoteCommand?(command)
            }
        }
        if let payload = CompanionSyncPayload.decode(fromContext: message) {
            Task { @MainActor [weak self] in
                self?.handleIncoming(payload)
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let payload = CompanionSyncPayload.decode(fromContext: userInfo) else { return }
        Task { @MainActor [weak self] in
            self?.handleIncoming(payload)
        }
    }
}
