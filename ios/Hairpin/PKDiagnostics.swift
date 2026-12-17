import GameKit
import HairpinKit
import SwiftUI

struct PKDiagnostics: View {
    let manager: GameCenterMatchManager
    @State private var copied = false

    static var isEnabled: Bool {
        #if DEBUG
        true
        #else
        Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }

    private var phase: String {
        switch manager.phase {
        case .idle: "idle"
        case .searching: "searching"
        case .connecting: "connecting"
        case .handshaking: "handshaking"
        case .lobbyReady: "ready"
        case .readyToRace: "racing"
        case .versionMismatch: "version mismatch"
        case .failed: "failed"
        }
    }

    private func report(at now: Date) -> String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        let player = GKLocalPlayer.local
        var lines = [
            "Hairpin \(version) (\(build)) · iOS \(UIDevice.current.systemVersion)",
            "Game Center authenticated: \(player.isAuthenticated)",
            "Multiplayer restricted: \(player.isMultiplayerGamingRestricted)",
            "Phase: \(phase)"
        ]
        if manager.isMatching, let start = manager.searchStarted {
            lines.append("Elapsed: \(Int(now.timeIntervalSince(start)))s")
        }
        return (lines + manager.log.events).joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let text = report(at: context.date)
                ScrollView {
                    Text(verbatim: text)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                Button {
                    UIPasteboard.general.string = text
                    copied = true
                } label: {
                    Label(copied ? "pk_copied_short" : "pk_copy_log", systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }
            .navigationTitle("pk_diagnostics")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
