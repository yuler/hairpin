import Foundation

/// Unlockable car body liveries rewarded by Campaign total star milestones.
public enum CarLivery: String, CaseIterable, Codable, Equatable, Hashable, Sendable, Identifiable {
    case stock
    case cobalt
    case crimson
    case emerald
    case apexGold

    public var id: String { rawValue }

    public var requiredStars: Int {
        switch self {
        case .stock: return 0
        case .cobalt: return 30
        case .crimson: return 60
        case .emerald: return 100
        case .apexGold: return 150
        }
    }

    public var titleKey: String {
        "livery_\(rawValue)"
    }

    public var primaryColor: RGBAColor {
        switch self {
        case .stock: return RGBAColor(r: 1.0, g: 1.0, b: 1.0)
        case .cobalt: return RGBAColor(r: 0.22, g: 0.74, b: 0.97)
        case .crimson: return RGBAColor(r: 1.0, g: 0.27, b: 0.23)
        case .emerald: return RGBAColor(r: 0.19, g: 0.82, b: 0.35)
        case .apexGold: return RGBAColor(r: 0.98, g: 0.75, b: 0.14)
        }
    }

    public func isUnlocked(totalStars: Int) -> Bool {
        totalStars >= requiredStars
    }
}

/// Unlockable drift tire-trail styles rewarded by Campaign total star milestones.
public enum TrailStyle: String, CaseIterable, Codable, Equatable, Hashable, Sendable, Identifiable {
    case classic
    case cyanPlasma
    case amberSpark
    case crimsonDrift
    case prismaticGold

    public var id: String { rawValue }

    public var requiredStars: Int {
        switch self {
        case .classic: return 0
        case .cyanPlasma: return 30
        case .amberSpark: return 60
        case .crimsonDrift: return 100
        case .prismaticGold: return 150
        }
    }

    public var titleKey: String {
        "trail_\(rawValue)"
    }

    public var primaryColor: RGBAColor {
        switch self {
        case .classic: return RGBAColor(r: 1.0, g: 1.0, b: 1.0)
        case .cyanPlasma: return RGBAColor(r: 0.22, g: 0.74, b: 0.97)
        case .amberSpark: return RGBAColor(r: 0.98, g: 0.62, b: 0.14)
        case .crimsonDrift: return RGBAColor(r: 1.0, g: 0.30, b: 0.26)
        case .prismaticGold: return RGBAColor(r: 0.98, g: 0.80, b: 0.22)
        }
    }

    public func isUnlocked(totalStars: Int) -> Bool {
        totalStars >= requiredStars
    }
}

/// Active player cosmetic loadout synced across Apple Watch and iPhone.
public struct CosmeticSelection: Codable, Equatable, Hashable, Sendable {
    public static let `default` = CosmeticSelection(livery: .stock, trail: .classic)

    public var livery: CarLivery
    public var trail: TrailStyle

    public init(livery: CarLivery = .stock, trail: TrailStyle = .classic) {
        self.livery = livery
        self.trail = trail
    }
}
