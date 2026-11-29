import Foundation

public enum SpeciesKind: String, Codable, CaseIterable, Equatable, Sendable {
    case glider
    case hunter
    case bloomer

    public var displayName: String {
        switch self {
        case .glider: "Glider"
        case .hunter: "Hunter"
        case .bloomer: "Bloomer"
        }
    }

    public var pluralName: String {
        switch self {
        case .glider: "Gliders"
        case .hunter: "Hunters"
        case .bloomer: "Bloomers"
        }
    }

    /// Base hue in turns (0...1) before an individual's inherited shift.
    public var baseHue: Double {
        switch self {
        case .glider: 0.50
        case .hunter: 0.76
        case .bloomer: 0.42
        }
    }

    var maxAge: Double {
        switch self {
        case .glider: 210
        case .hunter: 175
        case .bloomer: 280
        }
    }

    var metabolism: Double {
        switch self {
        case .glider: 1.55
        case .hunter: 1.75
        case .bloomer: 1.05
        }
    }

    var baseline: Genome {
        switch self {
        case .glider:
            Genome(speed: 96, size: 9.5, perception: 155, efficiency: 1.18,
                   reproductionThreshold: 74, hueShift: 0, glow: 0.92, wanderBias: 1.0)
        case .hunter:
            Genome(speed: 70, size: 14.5, perception: 200, efficiency: 0.92,
                   reproductionThreshold: 88, hueShift: 0, glow: 0.84, wanderBias: 0.72)
        case .bloomer:
            Genome(speed: 34, size: 21, perception: 120, efficiency: 1.32,
                   reproductionThreshold: 68, hueShift: 0, glow: 1.0, wanderBias: 0.42)
        }
    }
}

public enum OrganismBehaviorState: String, Codable, Equatable, Sendable {
    case wandering
    case seekingFood
    case feeding
    case fleeing
    case seekingMate
    case reproducing
    case dying

    public var displayName: String {
        switch self {
        case .wandering: "Wandering"
        case .seekingFood: "Seeking food"
        case .feeding: "Feeding"
        case .fleeing: "Fleeing"
        case .seekingMate: "Seeking a mate"
        case .reproducing: "Dividing"
        case .dying: "Fading"
        }
    }
}
