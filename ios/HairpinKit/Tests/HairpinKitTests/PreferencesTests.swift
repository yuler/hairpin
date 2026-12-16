import Foundation
import Testing
@testable import HairpinKit

@Suite("HairpinKit Preferences & Sync Tests")
struct PreferencesTests {
    @Test("Preferences last-write-wins merge keeps strictly newer update")
    func preferencesMergeLWW() {
        let older = HairpinPreferences(theme: .dark, language: .en, controlMode: .crown, updatedAt: 100)
        let newer = HairpinPreferences(theme: .light, language: .zhHans, controlMode: .roll, updatedAt: 200)

        #expect(older.merging(incoming: newer) == newer)
        #expect(newer.merging(incoming: older) == newer)

        let tied = HairpinPreferences(theme: .light, language: .system, controlMode: .crown, updatedAt: 100)
        #expect(older.merging(incoming: tied) == older)
    }

    @Test("Preferences backward-compatible decoding fills default sensitivities")
    func preferencesLegacyDecodingDefaults() throws {
        let legacyJSON = """
        {
          "theme": "light",
          "language": "zh-Hans",
          "controlMode": "roll",
          "updatedAt": 42
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(HairpinPreferences.self, from: legacyJSON)
        #expect(decoded.theme == .light)
        #expect(decoded.language == .zhHans)
        #expect(decoded.controlMode == .roll)
        #expect(decoded.crownSensitivityScale == 1.0)
        #expect(decoded.rollMaxDegrees == 34.0)
        #expect(decoded.updatedAt == 42)
    }

    @Test("Preferences last-write-wins merge carries sensitivity fields and stepping clamps cleanly")
    func preferencesSensitivityMergeAndStepping() {
        let older = HairpinPreferences(
            crownSensitivityScale: 0.8,
            rollMaxDegrees: 39.0,
            updatedAt: 10
        )
        let newer = HairpinPreferences(
            crownSensitivityScale: 1.4,
            rollMaxDegrees: 24.0,
            updatedAt: 20
        )
        let merged = older.merging(incoming: newer)
        #expect(merged.crownSensitivityScale == 1.4)
        #expect(merged.rollMaxDegrees == 24.0)

        // Stepping crown sensitivity (+1 = higher scale, -1 = lower scale)
        #expect(HairpinPreferences.steppedCrownSensitivity(from: 1.0, by: 1) == 1.2)
        #expect(HairpinPreferences.steppedCrownSensitivity(from: 1.6, by: 1) == 1.6)
        #expect(HairpinPreferences.steppedCrownSensitivity(from: 0.6, by: -1) == 0.6)

        // Stepping roll sensitivity (+1 = smaller angle / more sensitive, -1 = larger angle / calmer)
        #expect(HairpinPreferences.steppedRollMaxDegrees(from: 34.0, by: 1) == 29.0)
        #expect(HairpinPreferences.steppedRollMaxDegrees(from: 34.0, by: -1) == 39.0)
        #expect(HairpinPreferences.steppedRollMaxDegrees(from: 24.0, by: 1) == 24.0)
        #expect(HairpinPreferences.steppedRollMaxDegrees(from: 44.0, by: -1) == 44.0)

        #expect(HairpinPreferences(crownSensitivityScale: 0.6).crownSensitivityProgress == 0.0)
        #expect(HairpinPreferences(crownSensitivityScale: 1.6).crownSensitivityProgress == 1.0)
        #expect(HairpinPreferences(rollMaxDegrees: 44.0).rollSensitivityProgress == 0.0)
        #expect(HairpinPreferences(rollMaxDegrees: 34.0).rollSensitivityProgress == 0.5)
        #expect(HairpinPreferences(rollMaxDegrees: 24.0).rollSensitivityProgress == 1.0)
    }

    @Test("CrownSteeringFilter and RollSteeringFilter honor configured sensitivity")
    func filtersApplyConfiguredSensitivity() {
        var calmCrown = CrownSteeringFilter(sensitivityScale: 0.6)
        var sharpCrown = CrownSteeringFilter(sensitivityScale: 1.6)
        let calmFrame = calmCrown.update(crownDelta: 1.0, dt: 1.0 / 60.0)
        let sharpFrame = sharpCrown.update(crownDelta: 1.0, dt: 1.0 / 60.0)
        #expect(sharpFrame.steering > calmFrame.steering)
        #expect(abs(calmCrown.sensitivity - CrownSteeringFilter.baseSensitivity * 0.6) < 1e-6)
        #expect(abs(sharpCrown.sensitivity - CrownSteeringFilter.baseSensitivity * 1.6) < 1e-6)

        var calmRoll = RollSteeringFilter(maxRollDegrees: 33.0)
        var sharpRoll = RollSteeringFilter(maxRollDegrees: 18.0)
        calmRoll.lockNeutral(rollRadians: 0)
        sharpRoll.lockNeutral(rollRadians: 0)
        let angleRad = Math2D.degreesToRadians(18.0)
        let calmRollFrame = calmRoll.update(rollRadians: angleRad, dt: 1.0 / 60.0)
        let sharpRollFrame = sharpRoll.update(rollRadians: angleRad, dt: 1.0 / 60.0)
        #expect(sharpRollFrame.steering == 1.0)
        #expect(calmRollFrame.steering < 0.6)
    }

    @Test("Ping message helper round-trips")
    func pingMessageHelper() {
        let ping = CompanionSyncPayload.makePingMessage()
        #expect(CompanionSyncPayload.isPingMessage(ping))
        #expect(!CompanionSyncPayload.isPingMessage([:]))
    }

    @Test("Sync payload merges records by highest score and round-trips through WCSession context")
    func syncPayloadMergeAndRoundTrip() {
        let traceA = [TraceSample(x: 0.1, y: 0.2, isApex: true)]
        let traceB = [TraceSample(x: 0.4, y: 0.6, isApex: false)]

        let local = CompanionSyncPayload(
            preferences: HairpinPreferences(theme: .dark, language: .system, controlMode: .crown, updatedAt: 10),
            bestRecords: [
                "stage.s1": SyncedBestRecord(slotID: "stage.s1", bestScore: 1200, bestTrace: traceA, updatedAt: 10),
                "stage.s2": SyncedBestRecord(slotID: "stage.s2", bestScore: 900, bestTrace: traceA, updatedAt: 10),
            ]
        )
        let incoming = CompanionSyncPayload(
            preferences: HairpinPreferences(theme: .light, language: .en, controlMode: .roll, updatedAt: 20),
            bestRecords: [
                "stage.s1": SyncedBestRecord(slotID: "stage.s1", bestScore: 800, bestTrace: traceB, updatedAt: 25),
                "stage.s2": SyncedBestRecord(slotID: "stage.s2", bestScore: 1500, bestTrace: traceB, updatedAt: 25),
                "stage.s3": SyncedBestRecord(slotID: "stage.s3", bestScore: 2100, bestTrace: traceB, updatedAt: 25),
            ]
        )

        let merged = local.merging(incoming: incoming)
        #expect(merged.preferences == incoming.preferences)
        #expect(merged.bestRecords["stage.s1"]?.bestScore == 1200)
        #expect(merged.bestRecords["stage.s2"]?.bestScore == 1500)
        #expect(merged.bestRecords["stage.s3"]?.bestScore == 2100)

        let context = merged.encodeToContext()
        #expect(context != nil)
        let decoded = context.flatMap { CompanionSyncPayload.decode(fromContext: $0) }
        #expect(decoded == merged)
    }

    @Test("AppLanguage maps to expected locale identifiers")
    func appLanguageLocaleMapping() {
        #expect(AppLanguage.system.localeIdentifier == nil)
        #expect(AppLanguage.zhHans.localeIdentifier == "zh-Hans")
        #expect(AppLanguage.en.localeIdentifier == "en")
    }
}
