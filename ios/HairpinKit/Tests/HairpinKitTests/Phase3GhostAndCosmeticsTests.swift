import Foundation
import Testing
@testable import HairpinKit

@Suite("Phase 3 Ghost Car Replay & Star Milestone Cosmetics")
struct Phase3GhostAndCosmeticsTests {
    @Test("GhostRecording interpolates position and wrapped heading smoothly")
    func ghostRecordingInterpolatesCleanly() {
        let frames = [
            GhostFrame(time: 0.0, x: 0, y: 0, heading: 3.0),
            GhostFrame(time: 1.0, x: 100, y: -200, heading: -3.0),
        ]
        let recording = GhostRecording(frames: frames)
        let mid = recording.sample(at: 0.5)
        #expect(mid != nil)
        #expect(abs((mid?.x ?? 0) - 50.0) < 1e-6)
        #expect(abs((mid?.y ?? 0) - (-100.0)) < 1e-6)
        // Shortest path between +3.0 rad and -3.0 rad crosses +-pi cleanly.
        #expect(abs(abs(mid?.heading ?? 0) - .pi) < 0.05)
    }

    @Test("Time Trial RunEngine records non-empty GhostRecording in RunSummary")
    func timeTrialRecordsGhost() {
        let level = CampaignCatalog.level(1)
        let track = CampaignCatalog.generateTrack(for: 1)
        var engine = RunEngine(
            track: track,
            mode: .crown,
            runMode: .timeTrial,
            starThresholds: level.starThresholds
        )

        for _ in 0..<120 {
            engine.step(input: SteeringFrame(steering: 0), dt: 1.0 / 60.0)
        }

        let summary = engine.makeSummary()
        #expect(summary.ghost != nil)
        #expect((summary.ghost?.frames.count ?? 0) >= 10)
    }

    @Test("CarLivery and TrailStyle unlock at 0/30/60/100/150 star milestones")
    func cosmeticsStarUnlockThresholds() {
        #expect(CarLivery.stock.isUnlocked(totalStars: 0))
        #expect(!CarLivery.cobalt.isUnlocked(totalStars: 29))
        #expect(CarLivery.cobalt.isUnlocked(totalStars: 30))
        #expect(CarLivery.crimson.isUnlocked(totalStars: 60))
        #expect(CarLivery.emerald.isUnlocked(totalStars: 100))
        #expect(CarLivery.apexGold.isUnlocked(totalStars: 150))

        #expect(TrailStyle.classic.isUnlocked(totalStars: 0))
        #expect(TrailStyle.cyanPlasma.isUnlocked(totalStars: 30))
        #expect(TrailStyle.prismaticGold.isUnlocked(totalStars: 150))
    }

    @Test("HairpinPreferences encodes and decodes cosmetics backward-compatibly")
    func preferencesCosmeticsCodableRoundTrip() throws {
        let prefs = HairpinPreferences(
            cosmetics: CosmeticSelection(livery: .crimson, trail: .cyanPlasma),
            updatedAt: 500
        )
        let data = try JSONEncoder().encode(prefs)
        let decoded = try JSONDecoder().decode(HairpinPreferences.self, from: data)
        #expect(decoded.cosmetics == CosmeticSelection(livery: .crimson, trail: .cyanPlasma))
    }
}
