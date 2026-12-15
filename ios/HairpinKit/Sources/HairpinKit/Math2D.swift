import Foundation

public struct Vec2: Sendable, Equatable, Codable {
    public var x: Double
    public var y: Double

    public static let zero = Vec2(x: 0, y: 0)

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public var lengthSquared: Double {
        x * x + y * y
    }

    public var length: Double {
        lengthSquared.squareRoot()
    }

    public var normalized: Vec2 {
        let len = length
        guard len > 1e-9 else { return .zero }
        return Vec2(x: x / len, y: y / len)
    }

    /// Angle in radians measured from +X axis (standard atan2).
    public var angle: Double {
        atan2(y, x)
    }

    public func dot(_ other: Vec2) -> Double {
        x * other.x + y * other.y
    }

    public func cross(_ other: Vec2) -> Double {
        x * other.y - y * other.x
    }

    public func distance(to other: Vec2) -> Double {
        (self - other).length
    }

    /// Right-hand perpendicular vector for screen coordinates (+X right, +Y down).
    public var rightNormal: Vec2 {
        Vec2(x: -y, y: x)
    }

    public static func fromAngle(_ radians: Double, length: Double = 1.0) -> Vec2 {
        Vec2(x: cos(radians) * length, y: sin(radians) * length)
    }

    public static func + (lhs: Vec2, rhs: Vec2) -> Vec2 {
        Vec2(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }

    public static func - (lhs: Vec2, rhs: Vec2) -> Vec2 {
        Vec2(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }

    public static func * (lhs: Vec2, rhs: Double) -> Vec2 {
        Vec2(x: lhs.x * rhs, y: lhs.y * rhs)
    }

    public static func * (lhs: Double, rhs: Vec2) -> Vec2 {
        Vec2(x: lhs * rhs.x, y: lhs * rhs.y)
    }

    public static func / (lhs: Vec2, rhs: Double) -> Vec2 {
        Vec2(x: lhs.x / rhs, y: lhs.y / rhs)
    }
}

public enum Math2D {
    /// Wraps an angle in radians to (-pi, pi].
    public static func normalizeAngle(_ angle: Double) -> Double {
        var a = angle.truncatingRemainder(dividingBy: 2.0 * .pi)
        if a > .pi { a -= 2.0 * .pi }
        if a <= -.pi { a += 2.0 * .pi }
        return a
    }

    public static func degreesToRadians(_ degrees: Double) -> Double {
        degrees * .pi / 180.0
    }

    public static func radiansToDegrees(_ radians: Double) -> Double {
        radians * 180.0 / .pi
    }

    public static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        Swift.min(Swift.max(value, lower), upper)
    }

    public static func lerp(_ a: Double, _ b: Double, t: Double) -> Double {
        a + (b - a) * t
    }

    public static func lerp(_ a: Vec2, _ b: Vec2, t: Double) -> Vec2 {
        Vec2(x: lerp(a.x, b.x, t: t), y: lerp(a.y, b.y, t: t))
    }
}

/// Deterministic 64-bit SplitMix64 PRNG so daily tracks are 100% identical across OSes and runs.
public struct SplitMix64: Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed &+ 0x9E3779B97F4A7C15
    }

    public mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// Returns a deterministic Double in [0, 1).
    public mutating func nextUnit() -> Double {
        let upper = nextUInt64() >> 11
        // Explicitly use UInt64: `Int` is 32-bit on watchOS `arm64_32`, where `1 << 53` evaluates to 0.
        return Double(upper) * (1.0 / Double(UInt64(1) << 53))
    }

    /// Returns a deterministic Double in [lower, upper].
    public mutating func nextRange(_ lower: Double, _ upper: Double) -> Double {
        lower + (upper - lower) * nextUnit()
    }
}
