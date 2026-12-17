import Foundation

/// Run scoring / completion mode.
public enum RunMode: String, Codable, Equatable, Hashable, Sendable {
    /// Classic 30-second drift score attack (Daily Touge & Curated Stages S1–S4).
    case scoreAttack30s
    /// Point-to-point finish-line Time Trial (50 Campaign Levels).
    case timeTrial
}

/// Road surface grip category along a track segment.
public enum SurfaceType: String, Codable, Equatable, Hashable, Sendable, CaseIterable {
    case asphalt
    case wet
    case gravel
    case ice

    /// Grip multiplier applied to lateral grip recovery and minimum drift grip.
    public var gripMultiplier: Double {
        switch self {
        case .asphalt: return 1.0
        case .wet: return 0.78
        case .gravel: return 0.72
        case .ice: return 0.52
        }
    }

    /// Extra speed drag multiplier while driving on this surface.
    public var dragMultiplier: Double {
        switch self {
        case .asphalt: return 1.0
        case .wet: return 1.04
        case .gravel: return 1.16
        case .ice: return 0.94
        }
    }

    /// Short HUD code for non-asphalt surfaces (`nil` for dry asphalt).
    public var hudShortCode: String? {
        switch self {
        case .asphalt: return nil
        case .wet: return "WATER"
        case .gravel: return "GRAVEL"
        case .ice: return "ICE"
        }
    }

    /// Unified full-word HUD code for watchOS top bar (`nil` for dry asphalt).
    public var watchShortCode: String? {
        switch self {
        case .asphalt: return nil
        case .wet: return "WATER"
        case .gravel: return "GRAVEL"
        case .ice: return "ICE"
        }
    }

    /// SF Symbol icon for non-asphalt surfaces.
    public var sfSymbol: String? {
        switch self {
        case .asphalt: return nil
        case .wet: return "drop.fill"
        case .gravel: return "aqi.medium"
        case .ice: return "snowflake"
        }
    }
}

/// Summary tag describing a track's active surface or interactive mechanics for picker cards.
public enum TrackMechanicTag: String, Codable, Equatable, Hashable, Sendable, CaseIterable, Identifiable {
    case boostPad
    case wet
    case gravel
    case ice
    case obstacle

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .boostPad: return "bolt.fill"
        case .wet: return "drop.fill"
        case .gravel: return "aqi.medium"
        case .ice: return "snowflake"
        case .obstacle: return "exclamationmark.triangle.fill"
        }
    }

    public var labelKey: String {
        switch self {
        case .boostPad: return "mechanic_boost_pad"
        case .wet: return "mechanic_wet"
        case .gravel: return "mechanic_gravel"
        case .ice: return "mechanic_ice"
        case .obstacle: return "mechanic_obstacle"
        }
    }
}

/// Interactive on-road speed pad that triggers a brief surge when driven over.
public struct BoostPad: Sendable, Equatable, Codable, Identifiable {
    public let id: Int
    public let distance: Double
    public let length: Double
    /// Signed lateral offset from track centerline (`0` = center).
    public let lateralOffset: Double
    public let width: Double
    public let centerPoint: Vec2
    public let tangent: Vec2

    public init(
        id: Int,
        distance: Double,
        length: Double,
        lateralOffset: Double,
        width: Double,
        centerPoint: Vec2,
        tangent: Vec2
    ) {
        self.id = id
        self.distance = distance
        self.length = length
        self.lateralOffset = lateralOffset
        self.width = width
        self.centerPoint = centerPoint
        self.tangent = tangent
    }
}

/// Road barrier / cone obstacle placed on a lane side in higher-difficulty chapters.
public struct TrackObstacle: Sendable, Equatable, Codable, Identifiable {
    public let id: Int
    public let distance: Double
    public let lateralOffset: Double
    public let radius: Double
    public let position: Vec2

    public init(
        id: Int,
        distance: Double,
        lateralOffset: Double,
        radius: Double,
        position: Vec2
    ) {
        self.id = id
        self.distance = distance
        self.lateralOffset = lateralOffset
        self.radius = radius
        self.position = position
    }
}

/// Corner / road vocabulary used by the Segment Blueprint track generator.
public enum TrackSegmentKind: String, Codable, Equatable, Hashable, Sendable {
    case straight
    case gentleCurve
    case sCurve
    case hairpin180
    case doubleApex
    case chicane
    case chokePoint
}

/// Declarative road segment specification inside a `TrackBlueprint`.
public struct TrackSegmentSpec: Sendable, Equatable, Codable {
    public let kind: TrackSegmentKind
    /// Forward arc length budget in world units.
    public let length: Double
    /// Turn angle in degrees (`< 0` left, `> 0` right; ignored for `.straight` / `.chokePoint`).
    public let angleDegrees: Double
    /// Target road half-width for this segment.
    public let halfWidth: Double
    public let surface: SurfaceType
    public let hasBoostPad: Bool
    /// Optional obstacle side (`-1` left, `+1` right, `0` none).
    public let obstacleSide: Int

    public init(
        kind: TrackSegmentKind,
        length: Double,
        angleDegrees: Double = 0,
        halfWidth: Double = DailyTouge.defaultHalfWidth,
        surface: SurfaceType = .asphalt,
        hasBoostPad: Bool = false,
        obstacleSide: Int = 0
    ) {
        self.kind = kind
        self.length = length
        self.angleDegrees = angleDegrees
        self.halfWidth = halfWidth
        self.surface = surface
        self.hasBoostPad = hasBoostPad
        self.obstacleSide = obstacleSide
    }
}

/// Ordered segment blueprint compiled into a smooth `DailyTouge` track.
public struct TrackBlueprint: Sendable, Equatable, Codable {
    public let seed: DailySeed
    public let defaultHalfWidth: Double
    public let segments: [TrackSegmentSpec]

    public init(
        seed: DailySeed,
        defaultHalfWidth: Double = DailyTouge.defaultHalfWidth,
        segments: [TrackSegmentSpec]
    ) {
        self.seed = seed
        self.defaultHalfWidth = defaultHalfWidth
        self.segments = segments
    }
}
