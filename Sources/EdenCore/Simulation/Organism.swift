import Foundation

public struct Organism: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var species: SpeciesKind
    public var position: Vector2
    public var velocity: Vector2
    public var heading: Double
    public var energy: Double
    public var age: Double
    public var genome: Genome
    public var state: OrganismBehaviorState
    public var generation: Int
    public var lineageID: Int
    public var reproductionCooldown: Double
    public var actionCooldown: Double
    public var wanderAngle: Double
    public var stateLock: Double

    public init(
        id: UUID,
        species: SpeciesKind,
        position: Vector2,
        velocity: Vector2,
        heading: Double,
        energy: Double,
        age: Double,
        genome: Genome,
        state: OrganismBehaviorState,
        generation: Int,
        lineageID: Int,
        reproductionCooldown: Double,
        actionCooldown: Double,
        wanderAngle: Double,
        stateLock: Double
    ) {
        self.id = id
        self.species = species
        self.position = position
        self.velocity = velocity
        self.heading = heading
        self.energy = energy
        self.age = age
        self.genome = genome
        self.state = state
        self.generation = generation
        self.lineageID = lineageID
        self.reproductionCooldown = reproductionCooldown
        self.actionCooldown = actionCooldown
        self.wanderAngle = wanderAngle
        self.stateLock = stateLock
    }

    public var size: Double { genome.size }
    public var speed: Double { genome.speed }
    public var perceptionRadius: Double { genome.perception }
    public var reproductionThreshold: Double { genome.reproductionThreshold }

    public var summary: OrganismSummary {
        OrganismSummary(
            id: id,
            species: species,
            age: age,
            energy: energy,
            speed: genome.speed,
            size: genome.size,
            generation: generation,
            lineageID: lineageID,
            state: state,
            perception: genome.perception,
            efficiency: genome.efficiency,
            glow: genome.glow,
            hueShift: genome.hueShift,
            reproductionThreshold: genome.reproductionThreshold
        )
    }

    var isAlive: Bool { state != .dying }

    static func founder(
        species: SpeciesKind,
        position: Vector2,
        energy: Double,
        genome: Genome,
        lineageID: Int,
        rng: inout SplitMix64
    ) -> Organism {
        let heading = rng.nextDouble(in: 0...(Double.pi * 2))
        return Organism(
            id: UUID(),
            species: species,
            position: position,
            velocity: Vector2(angle: heading, length: genome.speed * 0.25),
            heading: heading,
            energy: energy,
            age: rng.nextDouble(in: 0...6),
            genome: genome,
            state: .wandering,
            generation: 0,
            lineageID: lineageID,
            reproductionCooldown: rng.nextDouble(in: 4...12),
            actionCooldown: rng.nextDouble(in: 1...8),
            wanderAngle: rng.nextDouble(in: -0.4...0.4),
            stateLock: 0
        )
    }
}

public struct OrganismSummary: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var species: SpeciesKind
    public var age: Double
    public var energy: Double
    public var speed: Double
    public var size: Double
    public var generation: Int
    public var lineageID: Int
    public var state: OrganismBehaviorState
    public var perception: Double
    public var efficiency: Double
    public var glow: Double
    public var hueShift: Double
    public var reproductionThreshold: Double

    public init(
        id: UUID,
        species: SpeciesKind,
        age: Double,
        energy: Double,
        speed: Double,
        size: Double,
        generation: Int,
        lineageID: Int,
        state: OrganismBehaviorState,
        perception: Double,
        efficiency: Double,
        glow: Double,
        hueShift: Double,
        reproductionThreshold: Double
    ) {
        self.id = id
        self.species = species
        self.age = age
        self.energy = energy
        self.speed = speed
        self.size = size
        self.generation = generation
        self.lineageID = lineageID
        self.state = state
        self.perception = perception
        self.efficiency = efficiency
        self.glow = glow
        self.hueShift = hueShift
        self.reproductionThreshold = reproductionThreshold
    }
}
