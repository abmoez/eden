import XCTest
@testable import EdenCore

final class SimulationTests: XCTestCase {
    func testOrganismsStayInsideTheWorld() {
        let engine = makeEngine(seed: 7, width: 900, height: 600)
        run(engine, seconds: 8)
        for organism in engine.organisms {
            XCTAssertTrue(organism.position.x >= 0 && organism.position.x <= 900)
            XCTAssertTrue(organism.position.y >= 0 && organism.position.y <= 600)
            XCTAssertTrue(organism.position.isFinite)
            XCTAssertTrue(organism.velocity.isFinite)
        }
    }

    func testEnergyFallsWithoutFood() {
        let configuration = quietConfig(minimumPopulation: 0, maxFood: 0, foodSpawn: 0)
        let organism = glider(at: Vector2(x: 200, y: 200), energy: 70)
        let engine = SimulationEngine(ecosystem: world(organisms: [organism], food: [], configuration: configuration), configuration: configuration)
        let start = engine.organisms[0].energy
        run(engine, seconds: 6)
        XCTAssertEqual(engine.foods.count, 0)
        XCTAssertLessThan(engine.organisms[0].energy, start - 4)
    }

    func testFeedingConsumesNutrientsAndRestoresEnergy() {
        let configuration = quietConfig(minimumPopulation: 0, foodSpawn: 0, reproduction: 0)
        let organism = glider(at: Vector2(x: 120, y: 120), energy: 30)
        let food = FoodParticle(position: Vector2(x: 120, y: 120), velocity: .zero, energy: 22, lifetime: 80, kind: .nutrient)
        let engine = SimulationEngine(ecosystem: world(organisms: [organism], food: [food], configuration: configuration), configuration: configuration)
        run(engine, seconds: 0.4)
        XCTAssertEqual(engine.foods.count, 0)
        XCTAssertGreaterThan(engine.organisms[0].energy, 40)
        XCTAssertGreaterThan(engine.ecosystem.feedings, 0)
    }

    func testPopulationAndFoodAreCapped() {
        var configuration = SimulationConfiguration.default
        configuration.maxOrganisms = 4
        configuration.minimumPopulation = 0
        configuration.reproductionChancePerSecond = 40
        configuration.mutationChance = 0
        configuration.maxFood = 6
        configuration.targetFood = 6
        configuration.foodSpawnPerSecond = 0
        var organisms: [Organism] = []
        for index in 0..<4 {
            var organism = glider(at: Vector2(x: 80 + Double(index * 40), y: 200), energy: 96)
            organism.reproductionCooldown = 0
            organism.age = 20
            organism.genome.reproductionThreshold = 60
            organisms.append(organism)
        }
        let engine = SimulationEngine(ecosystem: world(organisms: organisms, food: [], configuration: configuration), configuration: configuration)
        run(engine, seconds: 2)
        XCTAssertLessThanOrEqual(engine.organisms.filter(\.isAlive).count, 4)
        engine.dropFood()
        engine.dropFood()
        XCTAssertLessThanOrEqual(engine.foods.count, 6)
    }

    func testPauseFreezesProgressionAndResumeContinues() {
        let engine = makeEngine(seed: 3, width: 800, height: 500)
        engine.update(frameDelta: 0.1)
        let age = engine.age
        let ids = engine.organisms.map(\.id)
        engine.paused = true
        engine.update(frameDelta: 0.1)
        engine.update(frameDelta: 0.1)
        XCTAssertEqual(engine.age, age)
        XCTAssertEqual(engine.organisms.map(\.id), ids)
        engine.paused = false
        engine.update(frameDelta: 0.1)
        XCTAssertGreaterThan(engine.age, age)
    }

    func testOffspringInheritTraitsAndCanMutate() {
        var faithful = quietConfig(minimumPopulation: 0, foodSpawn: 0, reproduction: 80)
        faithful.mutationChance = 0
        let parent = readyParent(speed: 111)
        let engine = SimulationEngine(ecosystem: world(organisms: [parent], food: [], configuration: faithful), configuration: faithful)
        engine.advance(dt: 1.0 / 30.0)
        let children = engine.organisms.filter { $0.generation == 1 }
        XCTAssertEqual(children.count, 1)
        XCTAssertEqual(children[0].lineageID, parent.lineageID)
        XCTAssertNotEqual(children[0].id, parent.id)
        XCTAssertEqual(children[0].genome.speed, parent.genome.speed, accuracy: 0.001)
        XCTAssertLessThan(engine.organisms[0].energy, parent.energy)

        var mutable = faithful
        mutable.mutationChance = 1
        let mutatedParent = readyParent(speed: 100)
        let mutating = SimulationEngine(ecosystem: world(organisms: [mutatedParent], food: [], configuration: mutable), configuration: mutable)
        mutating.advance(dt: 1.0 / 30.0)
        let mutant = mutating.organisms.first { $0.generation == 1 }
        XCTAssertNotNil(mutant)
        XCTAssertNotEqual(mutant?.genome, mutatedParent.genome)
        XCTAssertEqual(mutating.ecosystem.mutations, 1)
    }

    func testRecoveryRestoresAThinPopulation() {
        var configuration = quietConfig(minimumPopulation: 10, foodSpawn: 0, reproduction: 0)
        configuration.minimumPopulation = 10
        let engine = SimulationEngine(
            ecosystem: world(organisms: [], food: [], configuration: configuration, recoveryCooldown: 0),
            configuration: configuration
        )
        engine.advance(dt: 1.0 / 30.0)
        XCTAssertGreaterThanOrEqual(engine.organisms.filter(\.isAlive).count, 10)
        XCTAssertTrue(engine.ecosystem.events.contains { $0.message.contains("bloom") })
    }

    func testDefaultWorldStaysBoundedOverTwoMinutes() {
        let engine = makeEngine(seed: 42, width: 1440, height: 900)
        let start = engine.organisms.filter(\.isAlive).count
        XCTAssertGreaterThan(start, 30)
        run(engine, seconds: 120)
        let living = engine.organisms.filter(\.isAlive).count
        XCTAssertGreaterThanOrEqual(living, 12)
        XCTAssertLessThanOrEqual(living, 220)
        XCTAssertLessThanOrEqual(engine.foods.count, 280)
        XCTAssertGreaterThan(engine.ecosystem.feedings, 0)
        XCTAssertGreaterThan(engine.summary.gliderCount, 0, "gliders \(engine.summary.gliderCount)")
        XCTAssertGreaterThan(engine.summary.hunterCount, 0, "hunters \(engine.summary.hunterCount)")
        XCTAssertGreaterThan(engine.summary.bloomerCount, 0, "bloomers \(engine.summary.bloomerCount)")
        XCTAssertEqual(engine.age, 120, accuracy: 0.05)
        for organism in engine.organisms {
            XCTAssertTrue(organism.position.x >= 0 && organism.position.x <= 1440)
            XCTAssertTrue(organism.position.y >= 0 && organism.position.y <= 900)
            XCTAssertTrue(organism.energy.isFinite)
        }
    }

    func testCreaturesMoveAwayFromAnActiveCursor() {
        let configuration = quietConfig(minimumPopulation: 0, foodSpawn: 0, reproduction: 0)
        let organism = glider(at: Vector2(x: 240, y: 200), energy: 80)
        let engine = SimulationEngine(ecosystem: world(organisms: [organism], food: [], configuration: configuration), configuration: configuration)
        engine.influence = WorldInfluence(cursor: Vector2(x: 180, y: 200), cursorActivity: 1)
        let start = engine.organisms[0].position.x
        run(engine, seconds: 1.2)
        XCTAssertGreaterThan(engine.organisms[0].position.x, start + 20)
    }

    func testBeatClockLocksOntoASteadyPulse() {
        var clock = BeatClock()
        let rate = 44_100.0
        let window = 2_205
        for step in 0..<160 {
            var samples = [Float](repeating: 0, count: window)
            if step.isMultiple(of: 10) {
                for index in 0..<500 { samples[index] = 0.8 }
            }
            clock.ingest(samples: samples, sampleRate: rate)
        }
        XCTAssertTrue(clock.isPlaying)
        XCTAssertEqual(clock.bpm, 120, accuracy: 6)
        clock.ingest(samples: [Float](repeating: 0, count: window * 20), sampleRate: rate)
        XCTAssertFalse(clock.isPlaying)
    }

    func testResizeKeepsEveryoneInside() {
        let engine = makeEngine(seed: 11, width: 800, height: 500)
        engine.resize(width: 1400, height: 900)
        for organism in engine.organisms {
            XCTAssertTrue(organism.position.x >= 0 && organism.position.x <= 1400)
            XCTAssertTrue(organism.position.y >= 0 && organism.position.y <= 900)
        }
        XCTAssertEqual(engine.ecosystem.environment.width, 1400)
    }

    func testResetReplacesThePopulation() {
        let engine = makeEngine(seed: 9, width: 800, height: 500)
        let original = Set(engine.organisms.map(\.id))
        engine.reset(seed: 99)
        let replaced = Set(engine.organisms.map(\.id))
        XCTAssertTrue(original.isDisjoint(with: replaced))
        XCTAssertGreaterThan(engine.organisms.count, 20)
        XCTAssertEqual(engine.age, 0)
    }

    func testLongFrameDeltaDoesNotExplodeTime() {
        let engine = makeEngine(seed: 4, width: 800, height: 500)
        engine.update(frameDelta: 30)
        XCTAssertLessThan(engine.age, 0.2)
    }

    private func run(_ engine: SimulationEngine, seconds: Double) {
        let steps = Int(seconds / (1.0 / 30.0))
        for _ in 0..<steps {
            engine.advance(dt: 1.0 / 30.0)
        }
    }

    private func makeEngine(seed: UInt64, width: Double, height: Double) -> SimulationEngine {
        SimulationEngine.makeNewWorld(width: width, height: height, seed: seed)
    }

    private func quietConfig(minimumPopulation: Int, maxFood: Int = 40, foodSpawn: Double, reproduction: Double = 0) -> SimulationConfiguration {
        var configuration = SimulationConfiguration.default
        configuration.minimumPopulation = minimumPopulation
        configuration.maxFood = maxFood
        configuration.targetFood = 0
        configuration.foodSpawnPerSecond = foodSpawn
        configuration.reproductionChancePerSecond = reproduction
        configuration.initialFood = 0
        configuration.initialOrganismTarget = 0
        return configuration
    }

    private func glider(at position: Vector2, energy: Double) -> Organism {
        var genome = SpeciesKind.glider.baseline
        genome.reproductionThreshold = 90
        return Organism(
            id: UUID(),
            species: .glider,
            position: position,
            velocity: .zero,
            heading: 0,
            energy: energy,
            age: 3,
            genome: genome,
            state: .wandering,
            generation: 0,
            lineageID: 1,
            reproductionCooldown: 30,
            actionCooldown: 30,
            wanderAngle: 0,
            stateLock: 0
        )
    }

    private func readyParent(speed: Double) -> Organism {
        var parent = glider(at: Vector2(x: 300, y: 300), energy: 95)
        parent.age = 20
        parent.reproductionCooldown = 0
        parent.genome.speed = speed
        parent.genome.reproductionThreshold = 60
        parent.lineageID = 7
        return parent
    }

    private func world(
        organisms: [Organism],
        food: [FoodParticle],
        configuration: SimulationConfiguration,
        recoveryCooldown: Double = 40
    ) -> Ecosystem {
        Ecosystem(
            organisms: organisms,
            food: food,
            environment: Environment(width: 800, height: 500),
            age: 0,
            births: 0,
            deaths: 0,
            feedings: 0,
            mutations: 0,
            rng: SplitMix64(seed: 1234),
            nextLineage: 20,
            events: [],
            mutationBoostRemaining: 0,
            recoveryCooldown: recoveryCooldown
        )
    }
}
