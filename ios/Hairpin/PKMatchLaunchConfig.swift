import Foundation
import HairpinKit

/// Resolved match launch configuration shared identically by host and guest after handshake validation.
struct PKMatchLaunchConfig: Identifiable, Equatable, Sendable {
    let id: UUID
    let roomCode: String
    let localSlot: PKPlayerSlot
    let opponentName: String
    let opponentControlMode: PhoneControlMode
    let winMode: PKWinMode
    let stageSlot: TrackSlot
    let stageSeed: UInt64
}
