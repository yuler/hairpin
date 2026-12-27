import Foundation

public extension DailyTouge {
    /// Summarizes the interactive mechanics and non-asphalt surfaces present on this track.
    var mechanicTags: [TrackMechanicTag] {
        var tags: [TrackMechanicTag] = []
        if !boostPads.isEmpty { tags.append(.boostPad) }
        var hasWet = false
        var hasGravel = false
        var hasIce = false
        for pt in points {
            switch pt.surface {
            case .asphalt: break
            case .wet: hasWet = true
            case .gravel: hasGravel = true
            case .ice: hasIce = true
            }
            if hasWet && hasGravel && hasIce { break }
        }
        if hasWet { tags.append(.wet) }
        if hasGravel { tags.append(.gravel) }
        if hasIce { tags.append(.ice) }
        if !obstacles.isEmpty { tags.append(.obstacle) }
        return tags
    }

    /// Deterministically assigns rotating Daily Touge surface zones, or curated S2–S4 featured surfaces,
    /// while keeping the start lead-in and finish runoff clean.
    internal static func dailyRotationSurfaces(
        seed: DailySeed,
        pointCount: Int
    ) -> [SurfaceType]? {
        guard pointCount > 90 else { return nil }
        let primarySurface: SurfaceType?
        let secondarySurface: SurfaceType?

        if seed.rawValue >= 10_000_000 {
            let rotation = abs(seed.rawValue) % 5
            primarySurface = switch rotation {
            case 0: .wet
            case 1: .gravel
            case 2: nil // Boost + Obstacles focus day
            case 3: .ice
            default: .gravel
            }
            secondarySurface = switch rotation {
            case 3: .wet
            default: nil
            }
        } else {
            switch seed {
            case CuratedStage.classicTouge.seed:
                primarySurface = .wet
                secondarySurface = nil
            case CuratedStage.hairpinRush.seed:
                primarySurface = .gravel
                secondarySurface = nil
            case CuratedStage.razorGorge.seed:
                primarySurface = .ice
                secondarySurface = nil
            case CuratedStage.mistRidge.seed:
                primarySurface = .wet
                secondarySurface = nil
            case CuratedStage.gravelPass.seed:
                primarySurface = .gravel
                secondarySurface = nil
            case CuratedStage.twinSwitchback.seed:
                primarySurface = .wet
                secondarySurface = .gravel
            case CuratedStage.frostCrest.seed:
                primarySurface = .ice
                secondarySurface = nil
            case CuratedStage.midnightAbyss.seed:
                primarySurface = .ice
                secondarySurface = .wet
            default:
                return nil
            }
        }

        var surfaces = Array(repeating: SurfaceType.asphalt, count: pointCount)
        let playableStart = 48
        let playableEnd = max(playableStart + 20, pointCount - 48)
        let zoneSpan = 26
        let gapSpan = 34
        let strideLen = zoneSpan + gapSpan

        var cursor = playableStart + 10
        var zoneIndex = 0
        while cursor + zoneSpan < playableEnd {
            let chosen: SurfaceType?
            if let sec = secondarySurface, zoneIndex % 2 == 1 {
                chosen = sec
            } else {
                chosen = primarySurface
            }
            if let chosen {
                for i in cursor..<min(playableEnd, cursor + zoneSpan) {
                    surfaces[i] = chosen
                }
            }
            cursor += strideLen
            zoneIndex += 1
        }
        return surfaces
    }

    internal static func dailyRotationInteractives(
        seed: DailySeed,
        points: [TrackPoint],
        startDistance: Double = 0
    ) -> (boostPads: [BoostPad], obstacles: [TrackObstacle]) {
        guard points.count > 90 else {
            return ([], [])
        }
        let includeObstacles: Bool
        if seed.rawValue >= 10_000_000 {
            let rotation = abs(seed.rawValue) % 5
            includeObstacles = (rotation == 2 || rotation == 4)
        } else {
            switch seed {
            case CuratedStage.classicTouge.seed, CuratedStage.mistRidge.seed, CuratedStage.frostCrest.seed:
                includeObstacles = false
            case CuratedStage.hairpinRush.seed, CuratedStage.razorGorge.seed,
                 CuratedStage.gravelPass.seed, CuratedStage.twinSwitchback.seed,
                 CuratedStage.midnightAbyss.seed:
                includeObstacles = true
            default:
                return ([], [])
            }
        }

        let startIdx = points.firstIndex(where: { $0.distance >= startDistance + 180.0 }) ?? 48
        let playableStart = min(max(48, startIdx), max(48, points.count - 60))
        let playableEnd = max(playableStart + 20, points.count - 52)
        let playableLength = max(0, points[playableEnd].distance - points[playableStart].distance)

        var boostPads: [BoostPad] = []
        var obstacles: [TrackObstacle] = []

        // Scale boost pad count smoothly with track length (~1 pad per 1,250u, minimum 3).
        let padCount = max(3, Int((playableLength / 1250.0).rounded()))
        let span = playableEnd - playableStart
        for k in 0..<padCount {
            let idx = playableStart + Int(Double(span) * (Double(k) + 0.35) / Double(padCount))
            guard idx < playableEnd else { continue }
            let pt = points[idx]
            boostPads.append(BoostPad(
                id: k,
                distance: pt.distance,
                length: 30.0,
                lateralOffset: 0.0,
                width: TrackLaneMetrics.boostPadWidth(forHalfWidth: pt.halfWidth),
                centerPoint: pt.position,
                tangent: pt.tangent
            ))
        }

        if includeObstacles {
            // Scale obstacle count smoothly with track length (~1 obstacle per 1,900u, minimum 2).
            let obsCount = max(2, Int((playableLength / 1900.0).rounded()))
            for k in 0..<obsCount {
                var idx = playableStart + Int(Double(span) * (Double(k) + 0.62) / Double(obsCount))
                guard idx < playableEnd else { continue }
                // Nudge obstacle out of any active lane-narrowing throat.
                if TrackLaneMetrics.isInNarrowingTransition(points: points, index: idx) {
                    let shifted = min(playableEnd - 1, idx + 14)
                    if !TrackLaneMetrics.isInNarrowingTransition(points: points, index: shifted) {
                        idx = shifted
                    } else {
                        continue
                    }
                }
                let pt = points[idx]
                let side: Double = (k % 2 == 0) ? 1.0 : -1.0
                let latOffset = TrackLaneMetrics.outerLaneCenterOffset(side: side, halfWidth: pt.halfWidth)
                let obsPos = pt.position + pt.normal * latOffset
                obstacles.append(TrackObstacle(
                    id: k,
                    distance: pt.distance,
                    lateralOffset: latOffset,
                    radius: 5.5,
                    position: obsPos
                ))
            }
        }

        return (boostPads, obstacles)
    }
}

public extension CampaignLevel {
    /// Summarizes the interactive mechanics and non-asphalt surfaces present in this level's blueprint.
    var mechanicTags: [TrackMechanicTag] {
        let bp = CampaignCatalog.blueprint(for: number)
        var tags: [TrackMechanicTag] = []
        if bp.segments.contains(where: { $0.hasBoostPad }) { tags.append(.boostPad) }
        if bp.segments.contains(where: { $0.surface == .wet }) { tags.append(.wet) }
        if bp.segments.contains(where: { $0.surface == .gravel }) { tags.append(.gravel) }
        if bp.segments.contains(where: { $0.surface == .ice }) { tags.append(.ice) }
        if bp.segments.contains(where: { $0.obstacleSide != 0 }) { tags.append(.obstacle) }
        return tags
    }
}

public extension CampaignChapter {
    /// Representative mechanic tags introduced or featured in this chapter.
    var mechanicTags: [TrackMechanicTag] {
        switch self {
        case .academy: return [.boostPad, .wet, .obstacle]
        case .canyon: return [.boostPad, .obstacle]
        case .monsoon: return [.wet, .gravel, .boostPad]
        case .gorge: return [.gravel, .obstacle, .boostPad]
        case .summit: return [.ice, .wet, .obstacle, .boostPad]
        case .volcano: return [.gravel, .obstacle, .boostPad]
        case .glacier: return [.ice, .wet, .boostPad]
        case .eclipse: return [.gravel, .obstacle, .boostPad]
        case .tempest: return [.wet, .gravel, .ice, .obstacle]
        case .zenith: return [.ice, .wet, .gravel, .obstacle, .boostPad]
        }
    }
}
