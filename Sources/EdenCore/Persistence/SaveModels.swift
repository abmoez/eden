import Foundation

public struct SaveFile: Codable, Equatable, Sendable {
    public static let currentSchema = 1

    public var schemaVersion: Int
    public var savedAt: Date
    public var ecosystem: Ecosystem
    public var speed: Double
    public var lowPower: Bool

    public init(
        schemaVersion: Int = SaveFile.currentSchema,
        savedAt: Date = Date(),
        ecosystem: Ecosystem,
        speed: Double,
        lowPower: Bool
    ) {
        self.schemaVersion = schemaVersion
        self.savedAt = savedAt
        self.ecosystem = ecosystem
        self.speed = speed
        self.lowPower = lowPower
    }
}

public enum LoadFailure: Error, Equatable {
    case missing
    case corrupt
    case incompatible(Int)
    case invalid
}
