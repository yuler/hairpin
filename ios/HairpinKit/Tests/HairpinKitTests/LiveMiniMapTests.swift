import Foundation
import Testing
@testable import HairpinKit

@Suite("Live Mini-Map Projection & Preferences")
struct LiveMiniMapTests {
    @Test("Vertical bottom-to-top projection maps start near bottom and finish near top")
    func verticalProjectionOrderingAndBounds() {
        let track = TrackSlot.curated(.hairpinRush).generateTrack()
        let mini = track.makeLiveMiniMapData(sampleCount: 64)

        #expect(mini.samples.count == 64)
        for sample in mini.samples {
            #expect(sample.point.x >= 0.0 && sample.point.x <= 1.0)
            #expect(sample.point.y >= 0.0 && sample.point.y <= 1.0)
            #expect(sample.progress >= 0.0 && sample.progress <= 1.0)
        }

        // Tracks progress in -Y, so start is near bottom (y ≈ 1) and finish near top (y ≈ 0).
        let firstY = mini.samples.first!.point.y
        let lastY = mini.samples.last!.point.y
        #expect(firstY > lastY)
        #expect(firstY >= 0.85)
        #expect(lastY <= 0.15)
    }

    @Test("Hairpin ticks and boost pads project within valid bounds")
    func hairpinTicksAndBoostPads() {
        let track = TrackSlot.campaign(5).generateTrack()
        let mini = track.makeLiveMiniMapData(sampleCount: 72)

        #expect(!mini.hairpinTicks.isEmpty)
        for tick in mini.hairpinTicks {
            #expect(tick.progress >= 0.0 && tick.progress <= 1.0)
            #expect(tick.turnDirection == -1.0 || tick.turnDirection == 1.0)
        }

        for pad in mini.boostPadPoints {
            #expect(pad.x >= 0.0 && pad.x <= 1.0)
            #expect(pad.y >= 0.0 && pad.y <= 1.0)
        }

        // World point mapping aligns the spawn start line (excluding rear apron) with sample[0].
        let spawnPoint = track.sample(atDistance: track.startDistance).position
        let startMapped = mini.mapWorldPoint(spawnPoint)
        #expect(abs(startMapped.x - mini.samples[0].point.x) < 1e-4)
        #expect(abs(startMapped.y - mini.samples[0].point.y) < 1e-4)
        #expect(abs(mini.samples[0].progress) < 1e-6)
        #expect(abs(mini.samples.last!.progress - 1.0) < 1e-6)
    }

    @Test("HairpinPreferences.showMiniMap defaults to true and decodes legacy JSON safely")
    func showMiniMapPreferencePersistence() throws {
        let defaults = HairpinPreferences()
        #expect(defaults.showMiniMap == true)

        var disabled = HairpinPreferences(showMiniMap: false)
        disabled.updatedAt = 1234
        let encoded = try JSONEncoder().encode(disabled)
        let decoded = try JSONDecoder().decode(HairpinPreferences.self, from: encoded)
        #expect(decoded.showMiniMap == false)

        // Legacy payload without `showMiniMap` key must default to `true`.
        let legacyJSON = Data("{\"theme\":\"dark\",\"language\":\"en\"}".utf8)
        let legacyDecoded = try JSONDecoder().decode(HairpinPreferences.self, from: legacyJSON)
        #expect(legacyDecoded.showMiniMap == true)
    }
}
