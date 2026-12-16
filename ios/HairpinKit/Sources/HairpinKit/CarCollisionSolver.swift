import Foundation

/// Tuning parameters for 2D capsule-based car-to-car collision in 1v1 PK.
public struct CarCollisionConfig: Sendable, Equatable {
    /// Half-length of the car body along its forward heading axis.
    public var halfLength: Double
    /// Half-width (capsule radius) of the car body.
    public var halfWidth: Double
    /// Elastic restitution coefficient in `[0, 1]` for normal impulse bounce.
    public var restitution: Double
    /// Extra positional separation margin applied symmetrically to prevent sticking.
    public var separationSlop: Double
    /// Minimum normal impulse applied when overlapping with near-zero closing velocity.
    public var minimumSeparationImpulse: Double
    /// Post-impact speed retention factor (velocity loss is the natural collision penalty).
    public var speedRetention: Double

    public static let `default` = CarCollisionConfig(
        halfLength: 12.0,
        halfWidth: 7.0,
        restitution: 0.45,
        separationSlop: 0.25,
        minimumSeparationImpulse: 8.0,
        speedRetention: 0.92
    )

    public init(
        halfLength: Double = 12.0,
        halfWidth: Double = 7.0,
        restitution: Double = 0.45,
        separationSlop: Double = 0.25,
        minimumSeparationImpulse: Double = 8.0,
        speedRetention: Double = 0.92
    ) {
        self.halfLength = max(halfWidth, halfLength)
        self.halfWidth = max(1.0, halfWidth)
        self.restitution = Math2D.clamp(restitution, min: 0.0, max: 1.0)
        self.separationSlop = max(0.0, separationSlop)
        self.minimumSeparationImpulse = max(0.0, minimumSeparationImpulse)
        self.speedRetention = Math2D.clamp(speedRetention, min: 0.5, max: 1.0)
    }
}

/// Emitted when host and guest cars physically collide, for haptics and spark particles.
public struct CarCollisionEvent: Sendable, Equatable, Codable {
    public let contactPoint: Vec2
    /// Unit contact normal pointing from host car toward guest car.
    public let normal: Vec2
    /// Closing relative speed along `normal` (`>= 0`).
    public let impactSpeed: Double
    /// Overlap depth prior to separation (`> 0`).
    public let penetration: Double

    public init(
        contactPoint: Vec2,
        normal: Vec2,
        impactSpeed: Double,
        penetration: Double = 0
    ) {
        self.contactPoint = contactPoint
        self.normal = normal
        self.impactSpeed = impactSpeed
        self.penetration = penetration
    }
}

/// Resolved symmetric positions and velocities for both cars after a collision.
public struct CarCollisionResolution: Sendable, Equatable {
    public let event: CarCollisionEvent
    public let hostPosition: Vec2
    public let hostVelocityAngle: Double
    public let hostSpeed: Double
    public let guestPosition: Vec2
    public let guestVelocityAngle: Double
    public let guestSpeed: Double
}

/// Deterministic, symmetric 2D capsule-vs-capsule collision detector and impulse solver.
public enum CarCollisionSolver {
    /// Tests host and guest car capsules for overlap and computes symmetric separation and velocity impulse.
    /// Returns `nil` when the two cars are not overlapping.
    public static func solve(
        host: CarState,
        guest: CarState,
        physicsConfig: DriftPhysicsConfig = .default,
        collisionConfig: CarCollisionConfig = .default
    ) -> CarCollisionResolution? {
        let radius = collisionConfig.halfWidth
        let halfSpine = max(0.0, collisionConfig.halfLength - radius)

        let hostForward = Vec2.fromAngle(host.carHeading)
        let guestForward = Vec2.fromAngle(guest.carHeading)

        let hostA = host.position - hostForward * halfSpine
        let hostB = host.position + hostForward * halfSpine
        let guestA = guest.position - guestForward * halfSpine
        let guestB = guest.position + guestForward * halfSpine

        let (closestHost, closestGuest) = closestPointsBetweenSegments(
            p1: hostA, q1: hostB,
            p2: guestA, q2: guestB
        )

        let delta = closestGuest - closestHost
        let distSq = delta.lengthSquared
        let minDist = radius * 2.0
        guard distSq < minDist * minDist else { return nil }

        let dist = distSq.squareRoot()
        let penetration = minDist - dist

        let normal: Vec2
        if dist > 1e-6 {
            normal = delta / dist
        } else {
            let centerDelta = guest.position - host.position
            if centerDelta.lengthSquared > 1e-6 {
                normal = centerDelta.normalized
            } else {
                // Deterministic fallback when both cars occupy the exact same point.
                let fallback = hostForward.rightNormal
                normal = fallback.lengthSquared > 1e-6 ? fallback.normalized : Vec2(x: 1, y: 0)
            }
        }

        let contactPoint = (closestHost + closestGuest) * 0.5

        // 1. Symmetric positional separation along the contact normal.
        let halfPush = penetration * 0.5 + collisionConfig.separationSlop
        let hostPos = host.position - normal * halfPush
        let guestPos = guest.position + normal * halfPush

        // 2. Symmetric normal velocity impulse for equal-mass cars.
        let hostVel = Vec2.fromAngle(host.velocityAngle, length: host.speed)
        let guestVel = Vec2.fromAngle(guest.velocityAngle, length: guest.speed)
        let relativeNormalVel = (guestVel - hostVel).dot(normal)
        let impactSpeed = max(0.0, -relativeNormalVel)

        let impulseMagnitude: Double
        if relativeNormalVel < 0 {
            impulseMagnitude = -(1.0 + collisionConfig.restitution) * relativeNormalVel * 0.5
        } else {
            impulseMagnitude = collisionConfig.minimumSeparationImpulse
        }

        let newHostVel = hostVel - normal * impulseMagnitude
        let newGuestVel = guestVel + normal * impulseMagnitude

        let maxSpeed = physicsConfig.maxSpeed * physicsConfig.nitroSpeedMultiplier
        let hostSpeed = Math2D.clamp(
            newHostVel.length * collisionConfig.speedRetention,
            min: physicsConfig.minSpeed,
            max: maxSpeed
        )
        let guestSpeed = Math2D.clamp(
            newGuestVel.length * collisionConfig.speedRetention,
            min: physicsConfig.minSpeed,
            max: maxSpeed
        )

        let hostVelAngle = newHostVel.lengthSquared > 1e-6 ? newHostVel.angle : host.velocityAngle
        let guestVelAngle = newGuestVel.lengthSquared > 1e-6 ? newGuestVel.angle : guest.velocityAngle

        let event = CarCollisionEvent(
            contactPoint: contactPoint,
            normal: normal,
            impactSpeed: impactSpeed,
            penetration: penetration
        )

        return CarCollisionResolution(
            event: event,
            hostPosition: hostPos,
            hostVelocityAngle: Math2D.normalizeAngle(hostVelAngle),
            hostSpeed: hostSpeed,
            guestPosition: guestPos,
            guestVelocityAngle: Math2D.normalizeAngle(guestVelAngle),
            guestSpeed: guestSpeed
        )
    }

    /// Closed-form closest points between two 2D line segments `[p1, q1]` and `[p2, q2]`.
    internal static func closestPointsBetweenSegments(
        p1: Vec2,
        q1: Vec2,
        p2: Vec2,
        q2: Vec2
    ) -> (Vec2, Vec2) {
        let eps = 1e-9
        let d1 = q1 - p1
        let d2 = q2 - p2
        let r = p1 - p2
        let a = d1.dot(d1)
        let e = d2.dot(d2)
        let f = d2.dot(r)

        var s: Double
        var t: Double

        if a <= eps && e <= eps {
            return (p1, p2)
        }
        if a <= eps {
            s = 0.0
            t = Math2D.clamp(f / e, min: 0.0, max: 1.0)
        } else {
            let c = d1.dot(r)
            if e <= eps {
                t = 0.0
                s = Math2D.clamp(-c / a, min: 0.0, max: 1.0)
            } else {
                let b = d1.dot(d2)
                let denom = a * e - b * b

                if denom > eps {
                    s = Math2D.clamp((b * f - c * e) / denom, min: 0.0, max: 1.0)
                } else {
                    // Parallel segments: anchor near midpoint so side-by-side contact centers cleanly.
                    s = 0.5
                }

                t = (b * s + f) / e
                if t < 0.0 {
                    t = 0.0
                    s = Math2D.clamp(-c / a, min: 0.0, max: 1.0)
                } else if t > 1.0 {
                    t = 1.0
                    s = Math2D.clamp((b - c) / a, min: 0.0, max: 1.0)
                }
            }
        }

        return (p1 + d1 * s, p2 + d2 * t)
    }
}
