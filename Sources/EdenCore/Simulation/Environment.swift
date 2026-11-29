import Foundation

public struct Environment: Codable, Equatable, Sendable {
    public var nutrientAbundance: Double
    public var currentStrength: Double
    public var currentAngle: Double
    public var livability: Double
    public var temperature: Double
    public var width: Double
    public var height: Double

    public init(
        nutrientAbundance: Double = 1,
        currentStrength: Double = 11,
        currentAngle: Double = 0.4,
        livability: Double = 1,
        temperature: Double = 0.55,
        width: Double,
        height: Double
    ) {
        self.nutrientAbundance = nutrientAbundance
        self.currentStrength = currentStrength
        self.currentAngle = currentAngle
        self.livability = livability
        self.temperature = temperature
        self.width = width
        self.height = height
    }

    public var current: Vector2 {
        Vector2(angle: currentAngle, length: currentStrength)
    }

    func contains(_ point: Vector2, inset: Double = 0) -> Bool {
        point.x >= inset && point.y >= inset && point.x <= width - inset && point.y <= height - inset
    }
}
