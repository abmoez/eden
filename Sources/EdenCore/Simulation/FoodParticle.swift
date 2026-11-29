import Foundation

public enum FoodKind: String, Codable, Equatable, Sendable {
    case nutrient
    case dropped
    case crumb
}

public struct FoodParticle: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var position: Vector2
    public var velocity: Vector2
    public var energy: Double
    public var age: Double
    public var lifetime: Double
    public var kind: FoodKind

    public init(
        id: UUID = UUID(),
        position: Vector2,
        velocity: Vector2,
        energy: Double,
        age: Double = 0,
        lifetime: Double,
        kind: FoodKind
    ) {
        self.id = id
        self.position = position
        self.velocity = velocity
        self.energy = energy
        self.age = age
        self.lifetime = lifetime
        self.kind = kind
    }
}
