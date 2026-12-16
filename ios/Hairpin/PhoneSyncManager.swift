import Foundation
import HairpinKit
import Observation
import WatchConnectivity

/// Bidirectional WatchConnectivity bridge on iPhone Companion.
/// Pushes theme/language/control preferences to Apple Watch and receives synced best records.
@MainActor
@Observable
final class PhoneSyncManager: NSObject, WCSessionDelegate, RemoteControlTransport {
    private(set) var isSupported: Bool = WCSession.isSupported()
    private(set) var isPaired: Bool = false
    private(set) var isWatchAppInstalled: Bool = false
    private(set) var isReachable: Bool = false
    private(set) var lastSyncedAt: Date?

    var isRemoteReachable: Bool { isReachable }

    private var onReceivePayload: (@MainActor (CompanionSyncPayload) -> Void)?
    private var onReceiveIdleRemoteCommand: (@MainActor (RemoteControlCommand) -> Void)?
    private var onReceiveActiveRemotePacket: (@MainActor (RemoteControlPacket) -> Void)?
    private var onReceiveActiveRemoteCommand: (@MainActor (RemoteControlCommand) -> Void)?
    private var isActivated: Bool = false

    func activate(onReceivePayload: @escaping @MainActor (CompanionSyncPayload) -> Void) {
        self.onReceivePayload = onReceivePayload
        guard !isActivated, WCSession.isSupported() else { return }
        isActivated = true
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Persistent idle handler owned by `CompanionHomeView` (never cleared when a race cover dismisses).
    func setIdleRemoteCommandHandler(_ handler: (@MainActor (RemoteControlCommand) -> Void)?) {
        self.onReceiveIdleRemoteCommand = handler
    }

    /// Active session handlers owned by `RemoteRaceView` while presented.
    func setActiveRemoteHandlers(
        onPacket: (@MainActor (RemoteControlPacket) -> Void)?,
        onCommand: (@MainActor (RemoteControlCommand) -> Void)?
    ) {
        self.onReceiveActiveRemotePacket = onPacket
        self.onReceiveActiveRemoteCommand = onCommand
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
              session.isPaired,
              session.isWatchAppInstalled,
              let context = payload.encodeToContext() else { return }

        try? session.updateApplicationContext(context)
        if session.isReachable {
            session.sendMessage(context, replyHandler: nil, errorHandler: nil)
        }
        lastSyncedAt = .now
    }

    /// Sends a lightweight haptic Ping to Apple Watch when the Watch app is reachable in foreground.
    @discardableResult
    func sendPing() -> Bool {
        guard WCSession.isSupported() else { return false }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return false }
        session.sendMessage(CompanionSyncPayload.makePingMessage(), replyHandler: nil, errorHandler: nil)
        return true
    }

    private func handleIncoming(_ payload: CompanionSyncPayload) {
        lastSyncedAt = .now
        onReceivePayload?(payload)
    }

    private func updateSessionFlags(paired: Bool, installed: Bool, reachable: Bool) {
        isPaired = paired
        isWatchAppInstalled = installed
        isReachable = reachable
    }

    // MARK: - WCSessionDelegate

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        let reachable = session.isReachable
        let payload = activationState == .activated
            ? CompanionSyncPayload.decode(fromContext: session.receivedApplicationContext)
            : nil

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.updateSessionFlags(paired: paired, installed: installed, reachable: reachable)
            if let payload {
                self.handleIncoming(payload)
            }
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        let reachable = session.isReachable
        Task { @MainActor [weak self] in
            self?.updateSessionFlags(paired: paired, installed: installed, reachable: reachable)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        let reachable = session.isReachable
        Task { @MainActor [weak self] in
            self?.updateSessionFlags(paired: paired, installed: installed, reachable: reachable)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let payload = CompanionSyncPayload.decode(fromContext: applicationContext) else { return }
        Task { @MainActor [weak self] in
            self?.handleIncoming(payload)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        if let command = RemoteControlCommand.decode(fromMessage: message) {
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let activeHandler = self.onReceiveActiveRemoteCommand {
                    activeHandler(command)
                } else {
                    self.onReceiveIdleRemoteCommand?(command)
                }
            }
        }
        if let payload = CompanionSyncPayload.decode(fromContext: message) {
            Task { @MainActor [weak self] in
                self?.handleIncoming(payload)
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        guard let packet = RemoteControlPacket.decodeBinary(messageData) else { return }
        Task { @MainActor [weak self] in
            self?.onReceiveActiveRemotePacket?(packet)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let payload = CompanionSyncPayload.decode(fromContext: userInfo) else { return }
        Task { @MainActor [weak self] in
            self?.handleIncoming(payload)
        }
    }
}
