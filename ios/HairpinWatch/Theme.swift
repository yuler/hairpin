import Foundation
import HairpinKit
import Observation
import SwiftUI

enum HPColor {
    static let background = Color.black
    static let barBackground = Color(red: 17 / 255, green: 17 / 255, blue: 20 / 255)
    static let statBackground = Color(red: 20 / 255, green: 20 / 255, blue: 23 / 255)
    static let ghostBackground = Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255)
    static let trackTrackBg = Color(red: 39 / 255, green: 39 / 255, blue: 42 / 255)

    static let dim = Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255)
    static let sub = Color(red: 161 / 255, green: 161 / 255, blue: 170 / 255)
    static let gold = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)
    static let cyan = Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255)
    static let cyanLight = Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255)
    static let cyanDarkInk = Color(red: 4 / 255, green: 19 / 255, blue: 28 / 255)
    static let goldDarkInk = Color(red: 9 / 255, green: 9 / 255, blue: 11 / 255)
    static let red = Color(red: 255 / 255, green: 69 / 255, blue: 58 / 255)
    static let redLight = Color(red: 255 / 255, green: 105 / 255, blue: 97 / 255)
    static let tailLight = Color(red: 255 / 255, green: 59 / 255, blue: 48 / 255)
    static let green = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
    static let hairline = Color.white.opacity(0.10)
}

enum HPFormat {
    static func score(_ value: Int) -> String {
        value.formatted(.number.grouping(.automatic))
    }

    static func seconds(_ value: Double) -> String {
        String(format: "%.1fs", max(0, value))
    }
}

struct DailyBestRecord: Codable, Equatable {
    let seedRawValue: Int
    let bestScore: Int
    let bestTrace: [TraceSample]
}

@MainActor
@Observable
final class DailyRecordStore {
    private static let modeKey = "hairpin.controlMode"
    private static let bestKeyPrefix = "hairpin.dailyBest."

    var controlMode: ControlMode {
        didSet {
            UserDefaults.standard.set(controlMode.rawValue, forKey: Self.modeKey)
        }
    }

    private(set) var todayBest: DailyBestRecord?

    init(todaySeed: DailySeed) {
        if let raw = UserDefaults.standard.string(forKey: Self.modeKey),
           let saved = ControlMode(rawValue: raw) {
            self.controlMode = saved
        } else {
            self.controlMode = .crown
        }
        self.todayBest = Self.loadBest(for: todaySeed)
    }

    func reload(for seed: DailySeed) {
        todayBest = Self.loadBest(for: seed)
    }

    /// Saves a completed run if it beats today's best score. Returns `true` if a new best was set.
    @discardableResult
    func record(summary: RunSummary) -> Bool {
        let previous = todayBest?.seedRawValue == summary.seed.rawValue ? todayBest?.bestScore : nil
        let isNewBest = previous == nil || summary.score > (previous ?? 0)
        if isNewBest {
            let record = DailyBestRecord(
                seedRawValue: summary.seed.rawValue,
                bestScore: summary.score,
                bestTrace: summary.trace
            )
            todayBest = record
            if let data = try? JSONEncoder().encode(record) {
                UserDefaults.standard.set(data, forKey: Self.bestKeyPrefix + String(summary.seed.rawValue))
            }
        }
        return isNewBest
    }

    private static func loadBest(for seed: DailySeed) -> DailyBestRecord? {
        let key = bestKeyPrefix + String(seed.rawValue)
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(DailyBestRecord.self, from: data)
    }
}
