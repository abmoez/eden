import Foundation

public struct Vector2: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = Vector2(x: 0, y: 0)

    public init(angle: Double, length: Double = 1) {
        self.x = cos(angle) * length
        self.y = sin(angle) * length
    }

    public var length: Double { hypot(x, y) }

    public var lengthSquared: Double { x * x + y * y }

    public var angle: Double { atan2(y, x) }

    public var isFinite: Bool { x.isFinite && y.isFinite }

    public func clamped(to maximum: Double) -> Vector2 {
        let magnitude = length
        guard magnitude > maximum, magnitude > 0 else { return self }
        return self * (maximum / magnitude)
    }

    public func normalized() -> Vector2 {
        let magnitude = length
        guard magnitude > 0.000_1 else { return .zero }
        return self / magnitude
    }

    public func distance(to other: Vector2) -> Double {
        hypot(x - other.x, y - other.y)
    }

    public func distanceSquared(to other: Vector2) -> Double {
        let dx = x - other.x
        let dy = y - other.y
        return dx * dx + dy * dy
    }

    public static func + (lhs: Vector2, rhs: Vector2) -> Vector2 {
        Vector2(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }

    public static func - (lhs: Vector2, rhs: Vector2) -> Vector2 {
        Vector2(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }

    public static func * (lhs: Vector2, rhs: Double) -> Vector2 {
        Vector2(x: lhs.x * rhs, y: lhs.y * rhs)
    }

    public static func / (lhs: Vector2, rhs: Double) -> Vector2 {
        Vector2(x: lhs.x / rhs, y: lhs.y / rhs)
    }

    public static func += (lhs: inout Vector2, rhs: Vector2) {
        lhs.x += rhs.x
        lhs.y += rhs.y
    }

    public static func *= (lhs: inout Vector2, rhs: Double) {
        lhs.x *= rhs
        lhs.y *= rhs
    }
}

public enum MathUtilities {
    public static func clamp<T: Comparable>(_ value: T, _ lower: T, _ upper: T) -> T {
        min(max(value, lower), upper)
    }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }
}
