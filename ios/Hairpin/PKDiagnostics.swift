import HairpinKit
import SwiftUI

struct PKDiagnostics: View {
    let manager: PKMatchManager
    @State private var copied = false
    @State private var relayURLDraft = PKRelayConfig.activeURLString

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
        var lines = [
            "Hairpin \(version) (\(build)) · iOS \(UIDevice.current.systemVersion)",
            "Driver: \(manager.localDisplayName)",
            "Transport: \(manager.activeTransportKind?.rawValue ?? "none")",
            "Relay URL: \(PKRelayConfig.activeURLString)",
            "Nearby LAN rooms: \(manager.nearbyRooms.count)",
            "Phase: \(phase)",
        ]
        if manager.isMatching, let start = manager.searchStarted {
            lines.append("Elapsed: \(Int(now.timeIntervalSince(start)))s")
        }
        return (lines + manager.log.events).joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("pk_relay_url_label")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        TextField(PKRelayConfig.defaultURLString, text: $relayURLDraft)
                            .textFieldStyle(.roundedBorder)
                            .font(.caption.monospaced())
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        Button("pk_save_nickname") {
                            PKRelayConfig.setOverride(relayURLDraft)
                            relayURLDraft = PKRelayConfig.activeURLString
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(.horizontal)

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
                    .padding(.bottom)
                }
            }
            .navigationTitle("pk_diagnostics")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
