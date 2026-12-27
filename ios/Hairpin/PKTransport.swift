import Foundation
import Network
import UIKit

/// Active underlying link carrying PK binary packets.
enum PKTransportKind: String, Equatable, Sendable {
    case lan = "LAN"
    case relay = "Relay"
}

/// A nearby PK host discovered over Bonjour / Peer-to-Peer Wi-Fi (AWDL).
struct PKNearbyRoom: Identifiable, Equatable, Sendable {
    let id: String
    let roomCode: String
    let hostName: String
    let endpoint: NWEndpoint

    static func == (lhs: PKNearbyRoom, rhs: PKNearbyRoom) -> Bool {
        lhs.id == rhs.id && lhs.roomCode == rhs.roomCode && lhs.hostName == rhs.hostName
    }
}

/// Relay endpoint configuration with optional Debug/TestFlight override in `PKDiagnostics`.
enum PKRelayConfig {
    static let defaultURLString = "wss://relay.hairpin.yuler.dev/ws"
    private static let overrideKey = "hairpin.pk.relayURLOverride"

    static var activeURLString: String {
        if let custom = UserDefaults.standard.string(forKey: overrideKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !custom.isEmpty {
            return custom
        }
        return defaultURLString
    }

    static func setOverride(_ value: String?) {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty || trimmed == defaultURLString {
            UserDefaults.standard.removeObject(forKey: overrideKey)
        } else {
            UserDefaults.standard.set(trimmed, forKey: overrideKey)
        }
    }

    static func websocketURL(role: String, roomCode: String) -> URL? {
        guard var components = URLComponents(string: activeURLString) else { return nil }
        components.queryItems = [
            URLQueryItem(name: "role", value: role),
            URLQueryItem(name: "room", value: roomCode),
        ]
        return components.url
    }
}

/// Local editable player nickname stored in `UserDefaults` (zero Game Center dependency).
enum PKPlayerIdentityStore {
    private static let key = "hairpin.pk.playerDisplayName"
    static let maxLength = 20

    @MainActor
    static func loadDisplayName() -> String {
        if let saved = UserDefaults.standard.string(forKey: key)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !saved.isEmpty {
            return String(saved.prefix(maxLength))
        }
        let device = UIDevice.current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !device.isEmpty {
            return String(device.prefix(maxLength))
        }
        return "Driver"
    }

    @MainActor
    static func saveDisplayName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolved = trimmed.isEmpty ? "Driver" : String(trimmed.prefix(maxLength))
        UserDefaults.standard.set(resolved, forKey: key)
        return resolved
    }
}
