import GameKit
import UIKit

extension GameCenterMatchManager {
    enum AuthState: Equatable {
        case idle
        case authenticating
        case authenticated(displayName: String)
        case unavailable(message: String)

        var isAuthenticated: Bool {
            if case .authenticated = self { return true }
            return false
        }
    }

    enum MatchPhase: Equatable {
        case idle
        case searching(roomCode: String)
        case connecting
        case handshaking(opponentName: String)
        /// Both players connected and handshake validated; waiting on `pk-ready` screen for Host to launch race.
        case lobbyReady(PKMatchLaunchConfig)
        case readyToRace(PKMatchLaunchConfig)
        case versionMismatch(local: UInt16, remote: UInt16)
        case failed(message: String)
    }

    var isSearching: Bool {
        if case .searching = phase { return true }
        return false
    }

    var isMatching: Bool {
        switch phase {
        case .searching, .connecting, .handshaking: return true
        default: return false
        }
    }

    // MARK: - Game Center Authentication

    func authenticateIfNeeded() {
        let localPlayer = GKLocalPlayer.local
        if localPlayer.isAuthenticated {
            authState = .authenticated(displayName: localPlayer.displayName)
            return
        }
        guard authState != .authenticating else { return }
        authState = .authenticating

        localPlayer.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor [weak self] in
                self?.handleAuthCallback(viewController: viewController, error: error)
            }
        }
    }

    private func handleAuthCallback(viewController: UIViewController?, error: (any Error)?) {
        if let error { record("authenticate", error: error) }
        if let viewController {
            presentAuthViewController(viewController)
            return
        }
        let localPlayer = GKLocalPlayer.local
        if localPlayer.isAuthenticated {
            authState = .authenticated(displayName: localPlayer.displayName)
        } else {
            let fallback = error?.localizedDescription
                ?? String(localized: "pk_gc_unavailable_fallback")
            authState = .unavailable(message: fallback)
        }
    }

    private func presentAuthViewController(_ vc: UIViewController) {
        guard let root = topMostViewController() else { return }
        if root.presentedViewController == nil {
            root.present(vc, animated: true)
        }
    }

    private func topMostViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
