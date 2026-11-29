import Foundation

public struct SimulationEvent: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var time: Double
    public var message: String

    public init(id: UUID = UUID(), time: Double, message: String) {
        self.id = id
        self.time = time
        self.message = message
    }
}

public enum VisualEventKind: String, Equatable, Sendable {
    case birth
    case death
    case feed
    case mutation
    case bloom
    case recovery
}

public struct VisualEvent: Equatable, Sendable {
    public var kind: VisualEventKind
    public var position: Vector2
    public var hue: Double

    public init(kind: VisualEventKind, position: Vector2, hue: Double) {
        self.kind = kind
        self.position = position
        self.hue = hue
    }
}

public struct EcosystemSummary: Equatable, Sendable {
    public var paused: Bool
    public var age: Double
    public var speed: Double
    public var lowPower: Bool
    public var organismCount: Int
    public var gliderCount: Int
    public var hunterCount: Int
    public var bloomerCount: Int
    public var foodCount: Int
    public var births: Int
    public var deaths: Int
    public var mutations: Int
    public var recentEvents: [String]

    public init(
        paused: Bool,
        age: Double,
        speed: Double,
        lowPower: Bool,
        organismCount: Int,
        gliderCount: Int,
        hunterCount: Int,
        bloomerCount: Int,
        foodCount: Int,
        births: Int,
        deaths: Int,
        mutations: Int,
        recentEvents: [String]
    ) {
        self.paused = paused
        self.age = age
        self.speed = speed
        self.lowPower = lowPower
        self.organismCount = organismCount
        self.gliderCount = gliderCount
        self.hunterCount = hunterCount
        self.bloomerCount = bloomerCount
        self.foodCount = foodCount
        self.births = births
        self.deaths = deaths
        self.mutations = mutations
        self.recentEvents = recentEvents
    }

    public static let empty = EcosystemSummary(
        paused: false, age: 0, speed: 1, lowPower: false,
        organismCount: 0, gliderCount: 0, hunterCount: 0, bloomerCount: 0,
        foodCount: 0, births: 0, deaths: 0, mutations: 0, recentEvents: []
    )
}
