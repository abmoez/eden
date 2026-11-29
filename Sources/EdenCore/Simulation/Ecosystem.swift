import Foundation

public struct Ecosystem: Codable, Equatable, Sendable {
    public var organisms: [Organism]
    public var food: [FoodParticle]
    public var environment: Environment
    public var age: Double
    public var births: Int
    public var deaths: Int
    public var feedings: Int
    public var mutations: Int
    public var rng: SplitMix64
    public var nextLineage: Int
    public var events: [SimulationEvent]
    public var mutationBoostRemaining: Double
    public var recoveryCooldown: Double

    public init(
        organisms: [Organism],
        food: [FoodParticle],
        environment: Environment,
        age: Double,
        births: Int,
        deaths: Int,
        feedings: Int,
        mutations: Int,
        rng: SplitMix64,
        nextLineage: Int,
        events: [SimulationEvent],
        mutationBoostRemaining: Double,
        recoveryCooldown: Double
    ) {
        self.organisms = organisms
        self.food = food
        self.environment = environment
        self.age = age
        self.births = births
        self.deaths = deaths
        self.feedings = feedings
        self.mutations = mutations
        self.rng = rng
        self.nextLineage = nextLineage
        self.events = events
        self.mutationBoostRemaining = mutationBoostRemaining
        self.recoveryCooldown = recoveryCooldown
    }

    public var isValid: Bool {
        guard environment.width >= 64, environment.height >= 64 else { return false }
        guard environment.width.isFinite, environment.height.isFinite else { return false }
        guard organisms.count <= 2_000, food.count <= 2_000 else { return false }
        for organism in organisms {
            guard organism.position.isFinite, organism.velocity.isFinite else { return false }
            guard organism.energy.isFinite, organism.age.isFinite, organism.genome.speed.isFinite else { return false }
        }
        for particle in food {
            guard particle.position.isFinite, particle.energy.isFinite else { return false }
        }
        return true
    }

    public static func makeInitial(
        width: Double,
        height: Double,
        seed: UInt64,
        configuration: SimulationConfiguration
    ) -> Ecosystem {
        let rng = SplitMix64(seed: seed)
        let environment = Environment(width: max(width, 320), height: max(height, 240))
        var ecosystem = Ecosystem(
            organisms: [],
            food: [],
            environment: environment,
            age: 0,
            births: 0,
            deaths: 0,
            feedings: 0,
            mutations: 0,
            rng: rng,
            nextLineage: 1,
            events: [],
            mutationBoostRemaining: 0,
            recoveryCooldown: 25
        )
        ecosystem.rng = rng
        let areaScale = (environment.width * environment.height) / (1_710.0 * 1_107.0)
        let population = MathUtilities.clamp(
            Int(Double(configuration.initialOrganismTarget) * max(0.75, min(areaScale, 1.25))),
            40,
            80
        )
        let mix: [(SpeciesKind, Double)] = [(.glider, 0.46), (.hunter, 0.24), (.bloomer, 0.30)]
        for _ in 0..<population {
            let roll = ecosystem.rng.nextUnit()
            let species: SpeciesKind
            if roll < mix[0].1 {
                species = .glider
            } else if roll < mix[0].1 + mix[1].1 {
                species = .hunter
            } else {
                species = .bloomer
            }
            ecosystem.addFounder(species)
        }
        let foodCount = MathUtilities.clamp(configuration.initialFood, 0, configuration.maxFood)
        for _ in 0..<foodCount {
            ecosystem.spawnFood(kind: .nutrient, around: nil, configuration: configuration)
        }
        ecosystem.record("The shallows woke up.")
        return ecosystem
    }

    mutating func addFounder(_ species: SpeciesKind) {
        let genome = species.baseline.varied(for: species, rng: &rng)
        let position = randomPosition(avoidTopBand: true)
        let energy = rng.nextDouble(in: 58...82)
        let lineage = nextLineage
        nextLineage += 1
        organisms.append(Organism.founder(
            species: species,
            position: position,
            energy: energy,
            genome: genome,
            lineageID: lineage,
            rng: &rng
        ))
    }

    mutating func spawnFood(kind: FoodKind, around origin: Vector2?, configuration: SimulationConfiguration) {
        guard food.count < configuration.maxFood else { return }
        let position: Vector2
        if let origin {
            position = Vector2(
                x: MathUtilities.clamp(origin.x + rng.nextDouble(in: -70...70), 8, environment.width - 8),
                y: MathUtilities.clamp(origin.y + rng.nextDouble(in: -50...50), 8, environment.height - 8)
            )
        } else {
            position = randomPosition(avoidTopBand: false)
        }
        let drift = Vector2(
            angle: environment.currentAngle + rng.nextDouble(in: -0.8...0.8),
            length: rng.nextDouble(in: 4...14)
        )
        let energy: Double
        let lifetime: Double
        switch kind {
        case .nutrient:
            energy = configuration.foodEnergy
            lifetime = rng.nextDouble(in: 48...78)
        case .dropped:
            energy = configuration.foodEnergy * 1.15
            lifetime = rng.nextDouble(in: 36...60)
        case .crumb:
            energy = configuration.foodEnergy * 0.55
            lifetime = rng.nextDouble(in: 20...36)
        }
        food.append(FoodParticle(
            position: position,
            velocity: drift,
            energy: energy,
            lifetime: lifetime,
            kind: kind
        ))
    }

    mutating func randomPosition(avoidTopBand: Bool) -> Vector2 {
        let topLimit = avoidTopBand ? environment.height * 0.82 : environment.height - 16
        return Vector2(
            x: rng.nextDouble(in: 20...(max(21, environment.width - 20))),
            y: rng.nextDouble(in: 20...max(21, topLimit))
        )
    }

    mutating func record(_ message: String) {
        events.append(SimulationEvent(time: age, message: message))
        if events.count > 12 {
            events.removeFirst(events.count - 12)
        }
    }
}
