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
