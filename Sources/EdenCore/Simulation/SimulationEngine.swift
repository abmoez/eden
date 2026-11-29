import Foundation

public final class SimulationEngine {
    public private(set) var ecosystem: Ecosystem
    public let configuration: SimulationConfiguration
    public var paused = false
    public var suspended = false
    public var speed: Double = 1
    public var lowPower = false
    public var influence = WorldInfluence.idle

    private var accumulator = 0.0
    private var visualEvents: [VisualEvent] = []

    public init(ecosystem: Ecosystem, configuration: SimulationConfiguration = .default) {
        self.ecosystem = ecosystem
        self.configuration = configuration
    }

    public static func makeNewWorld(
        width: Double,
        height: Double,
        seed: UInt64 = UInt64.random(in: 1...UInt64.max),
        configuration: SimulationConfiguration = .default
    ) -> SimulationEngine {
        SimulationEngine(
            ecosystem: Ecosystem.makeInitial(
                width: width,
                height: height,
                seed: seed,
                configuration: configuration
            ),
            configuration: configuration
        )
    }

    public var organisms: [Organism] { ecosystem.organisms }
    public var foods: [FoodParticle] { ecosystem.food }
    public var age: Double { ecosystem.age }

    public var summary: EcosystemSummary {
        var gliders = 0
        var hunters = 0
        var bloomers = 0
        for organism in ecosystem.organisms where organism.isAlive {
            switch organism.species {
            case .glider: gliders += 1
            case .hunter: hunters += 1
            case .bloomer: bloomers += 1
            }
        }
        return EcosystemSummary(
            paused: paused,
            age: ecosystem.age,
            speed: speed,
            lowPower: lowPower,
            organismCount: gliders + hunters + bloomers,
            gliderCount: gliders,
            hunterCount: hunters,
            bloomerCount: bloomers,
            foodCount: ecosystem.food.count,
            births: ecosystem.births,
            deaths: ecosystem.deaths,
            mutations: ecosystem.mutations,
            recentEvents: ecosystem.events.suffix(4).map(\.message).reversed()
        )
    }

    public var organismSummaries: [OrganismSummary] {
        ecosystem.organisms.filter(\.isAlive).map(\.summary).sorted { lhs, rhs in
            if lhs.species == rhs.species { return lhs.energy > rhs.energy }
            return lhs.species.rawValue < rhs.species.rawValue
        }
    }

    public func update(frameDelta: Double) {
        guard !paused, !suspended else {
            accumulator = 0
            return
        }
        let step = lowPower ? max(configuration.fixedStep, 1.0 / 15.0) : configuration.fixedStep
        let scaled = min(max(frameDelta, 0), 0.1) * MathUtilities.clamp(speed, 0.1, 4)
        accumulator += scaled
        var steps = 0
        let limit = lowPower ? 2 : 4
        while accumulator >= step, steps < limit {
            advance(dt: step)
            accumulator -= step
            steps += 1
        }
        if steps == limit {
            accumulator = 0
        }
    }

    public func drainVisualEvents() -> [VisualEvent] {
        let events = visualEvents
        visualEvents.removeAll(keepingCapacity: true)
        return events
    }

    public func dropFood() {
        let origin = Vector2(
            x: ecosystem.environment.width * (0.35 + ecosystem.rng.nextUnit() * 0.4),
            y: ecosystem.environment.height * (0.28 + ecosystem.rng.nextUnit() * 0.4)
        )
        let amount = min(16, configuration.maxFood - ecosystem.food.count)
        guard amount > 0 else {
            ecosystem.record("The water is already rich with nutrients.")
            return
        }
        for _ in 0..<amount {
            ecosystem.spawnFood(kind: .dropped, around: origin, configuration: configuration)
        }
        visualEvents.append(VisualEvent(kind: .bloom, position: origin, hue: 0.10))
        ecosystem.record("A handful of nutrients drifted in.")
    }

    public func triggerMutation() {
        ecosystem.mutationBoostRemaining = 16
        let candidates = ecosystem.organisms.indices.filter { ecosystem.organisms[$0].isAlive }
        let picks = Array(candidates.shuffled(using: &ecosystem.rng).prefix(4))
        for index in picks {
            let species = ecosystem.organisms[index].species
            var genome = ecosystem.organisms[index].genome
            var rng = ecosystem.rng
            genome = genome.mutated(for: species, rng: &rng)
            ecosystem.rng = rng
            ecosystem.organisms[index].genome = genome
            ecosystem.mutations += 1
            visualEvents.append(VisualEvent(
                kind: .mutation,
                position: ecosystem.organisms[index].position,
                hue: species.baseHue + ecosystem.organisms[index].genome.hueShift
            ))
        }
        ecosystem.record("A mutation rippled through the water.")
    }

    public func reset(seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        let width = ecosystem.environment.width
        let height = ecosystem.environment.height
        ecosystem = Ecosystem.makeInitial(
            width: width,
            height: height,
            seed: seed,
            configuration: configuration
        )
        visualEvents.removeAll(keepingCapacity: true)
        visualEvents.append(VisualEvent(
            kind: .recovery,
            position: Vector2(x: width * 0.5, y: height * 0.42),
            hue: 0.50
        ))
        accumulator = 0
    }

    public func resize(width: Double, height: Double) {
        let width = max(width, 320)
        let height = max(height, 240)
        let oldWidth = max(ecosystem.environment.width, 1)
        let oldHeight = max(ecosystem.environment.height, 1)
        let scaleX = width / oldWidth
        let scaleY = height / oldHeight
        for index in ecosystem.organisms.indices {
            ecosystem.organisms[index].position.x *= scaleX
            ecosystem.organisms[index].position.y *= scaleY
        }
        for index in ecosystem.food.indices {
            ecosystem.food[index].position.x *= scaleX
            ecosystem.food[index].position.y *= scaleY
        }
        ecosystem.environment.width = width
        ecosystem.environment.height = height
        clampEveryone()
    }

    /// Directly advances one fixed step. Used by tests that need exact timing.
    func advance(dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        tickEnvironment(dt)
        tickFood(dt)
        var index = SpatialIndex()
        index.rebuild(organisms: ecosystem.organisms, food: ecosystem.food)
        for organismIndex in ecosystem.organisms.indices {
            if ecosystem.organisms[organismIndex].state == .dying {
                tickDying(organismIndex, dt: dt)
            } else {
                tickOrganism(organismIndex, dt: dt, index: index)
            }
        }
        index.rebuild(organisms: ecosystem.organisms, food: ecosystem.food)
        resolveMeals(index)
        resolvePredation()
        resolveReproduction(dt)
        resolveDeaths()
        recoverIfNeeded()
        ecosystem.age += dt
        ecosystem.mutationBoostRemaining = max(0, ecosystem.mutationBoostRemaining - dt)
        ecosystem.recoveryCooldown = max(0, ecosystem.recoveryCooldown - dt)
        if visualEvents.count > 48 {
            visualEvents.removeFirst(visualEvents.count - 48)
        }
    }

    private func tickEnvironment(_ dt: Double) {
        ecosystem.environment.currentAngle += 0.045 * dt
        if ecosystem.environment.currentAngle > .pi * 2 {
            ecosystem.environment.currentAngle -= .pi * 2
        }
        let target = configuration.targetFood
        guard ecosystem.food.count < min(target, configuration.maxFood) else { return }
        let rate = configuration.foodSpawnPerSecond * ecosystem.environment.nutrientAbundance * dt
        var expected = rate
        while expected > 0 {
            let roll = expected >= 1 ? 1 : expected
            if ecosystem.rng.chance(roll) {
                ecosystem.spawnFood(kind: .nutrient, around: nil, configuration: configuration)
            }
            expected -= 1
            if ecosystem.food.count >= configuration.maxFood { break }
        }
    }

    private func tickFood(_ dt: Double) {
        var keep: [FoodParticle] = []
        keep.reserveCapacity(ecosystem.food.count)
        for var particle in ecosystem.food {
            particle.age += dt
            if particle.age >= particle.lifetime { continue }
            let noise = Vector2(
                angle: ecosystem.environment.currentAngle + ecosystem.rng.nextDouble(in: -1.2...1.2),
                length: 6
            )
            particle.velocity = (particle.velocity * 0.96) + (noise * 0.04) + (ecosystem.environment.current * 0.02)
            particle.velocity = particle.velocity.clamped(to: 22)
            particle.position += particle.velocity * dt
            particle.position.x = MathUtilities.clamp(particle.position.x, 4, ecosystem.environment.width - 4)
            particle.position.y = MathUtilities.clamp(particle.position.y, 4, ecosystem.environment.height - 4)
            keep.append(particle)
        }
        if keep.count > configuration.maxFood {
            keep.removeLast(keep.count - configuration.maxFood)
        }
        ecosystem.food = keep
    }

    private func tickDying(_ index: Int, dt: Double) {
        ecosystem.organisms[index].stateLock -= dt
        ecosystem.organisms[index].velocity = .zero
    }

    private func tickOrganism(_ index: Int, dt: Double, index spatial: SpatialIndex) {
        var organism = ecosystem.organisms[index]
        organism.age += dt
        organism.reproductionCooldown = max(0, organism.reproductionCooldown - dt)
        organism.actionCooldown = max(0, organism.actionCooldown - dt)
        if organism.stateLock > 0 {
            organism.stateLock -= dt
        }

        let activity = 0.88 + ecosystem.environment.temperature * 0.22
        let maxSpeed = organism.genome.speed * activity
        var force = steeringForce(for: &organism, maxSpeed: maxSpeed, spatial: spatial)
        force += boundaryForce(organism.position)
        force += ecosystem.environment.current * (0.35 + influence.beat * 1.15)
        force += cursorForce(for: organism, maxSpeed: maxSpeed)
        force = force.clamped(to: maxSpeed * (2.2 + influence.beat))

        organism.velocity += force * dt
        if influence.beat > 0.08 {
            let kick = influence.beat * (organism.species == .bloomer ? 0.4 : 1)
            organism.velocity += Vector2(angle: organism.heading, length: maxSpeed * 2.4 * kick) * dt
        }
        let speedLimit = maxSpeed * (1 + 0.28 * influence.beat)
        organism.velocity = organism.velocity.clamped(to: speedLimit)
        organism.velocity *= 0.985
        if organism.velocity.length > 3 {
            let desired = organism.velocity.angle
            var delta = desired - organism.heading
            while delta > .pi { delta -= .pi * 2 }
            while delta < -.pi { delta += .pi * 2 }
            organism.heading += delta * min(1, dt * 4.5)
        }
        organism.position += organism.velocity * dt
        contain(&organism, width: ecosystem.environment.width, height: ecosystem.environment.height)

        let moving = organism.velocity.length / max(maxSpeed, 1)
        let cost = organism.species.metabolism
            * (1 / max(organism.genome.efficiency, 0.4))
            * ecosystem.environment.livability
            * (0.62 + moving * 0.85)
        var delta = cost
        if organism.species == .bloomer {
            delta -= 0.22
        }
        organism.energy = MathUtilities.clamp(organism.energy - delta * dt, 0, configuration.maxEnergy)

        if organism.age > organism.species.maxAge {
            let pressure = min(0.4, (organism.age - organism.species.maxAge) / 50)
            if ecosystem.rng.chance(pressure * dt) {
                beginDeath(&organism, crumb: ecosystem.rng.chance(0.45))
            }
        }
        if organism.energy <= 0, organism.state != .dying {
            beginDeath(&organism, crumb: ecosystem.rng.chance(0.55))
        }
        ecosystem.organisms[index] = organism
    }

    private func steeringForce(for organism: inout Organism, maxSpeed: Double, spatial: SpatialIndex) -> Vector2 {
        let neighbors = spatial.organismIndices(near: organism.position, radius: max(organism.perceptionRadius, 80), excluding: organism.id)
        let foods = spatial.foodIndices(near: organism.position, radius: organism.perceptionRadius)
        organism.wanderAngle += ecosystem.rng.nextDouble(in: -1.1...1.1) * organism.genome.wanderBias * 0.35
        organism.wanderAngle = MathUtilities.clamp(organism.wanderAngle, -0.9, 0.9)

        var force = Vector2.zero
        switch organism.species {
        case .glider:
            if let threat = nearest(in: neighbors, to: organism, where: { ecosystem.organisms[$0].species == .hunter && ecosystem.organisms[$0].position.distance(to: organism.position) < 120 }) {
                if organism.stateLock <= 0 { organism.state = .fleeing }
                force += flee(from: ecosystem.organisms[threat].position, organism: organism, maxSpeed: maxSpeed) * 1.7
            } else if let meal = nearestFood(foods, to: organism.position) {
                if organism.stateLock <= 0 { organism.state = .seekingFood }
                force += seek(ecosystem.food[meal].position, organism: organism, maxSpeed: maxSpeed) * 1.25
            } else {
                if organism.stateLock <= 0 { organism.state = .wandering }
                force += wander(organism, maxSpeed: maxSpeed * 0.72) * 0.9
            }
            force += separate(organism, neighbors: neighbors, desired: 34) * 0.85
        case .hunter:
            let hungry = organism.energy < 46 && organism.actionCooldown <= 0
            if hungry, let prey = nearest(in: neighbors, to: organism, where: { isPrey($0, for: organism) }) {
                if organism.stateLock <= 0 { organism.state = .seekingFood }
                force += seek(ecosystem.organisms[prey].position, organism: organism, maxSpeed: maxSpeed) * 1.45
            } else if let meal = nearestFood(foods, to: organism.position) {
                if organism.stateLock <= 0 { organism.state = .seekingFood }
                force += seek(ecosystem.food[meal].position, organism: organism, maxSpeed: maxSpeed) * 1.05
            } else {
                if organism.stateLock <= 0 { organism.state = .wandering }
                force += wander(organism, maxSpeed: maxSpeed * 0.55) * 0.8
            }
            force += separate(organism, neighbors: neighbors, desired: 48, sameSpeciesOnly: true) * 0.55
        case .bloomer:
            if organism.energy < 52, let meal = nearestFood(foods, to: organism.position) {
                if organism.stateLock <= 0 { organism.state = .seekingFood }
                force += seek(ecosystem.food[meal].position, organism: organism, maxSpeed: maxSpeed) * 0.7
            } else if organism.stateLock <= 0 {
                organism.state = .wandering
            }
            force += wander(organism, maxSpeed: maxSpeed * 0.75) * 0.4
            force += separate(organism, neighbors: neighbors, desired: 78) * 1.35
            if organism.actionCooldown <= 0, ecosystem.food.count < configuration.maxFood - 2 {
                ecosystem.spawnFood(kind: .nutrient, around: organism.position, configuration: configuration)
                organism.actionCooldown = ecosystem.rng.nextDouble(in: 9...14)
            }
        }
        return force
    }

    private func isPrey(_ index: Int, for hunter: Organism) -> Bool {
        let other = ecosystem.organisms[index]
        guard other.isAlive, hunter.species == .hunter else { return false }
        return other.species == .glider
    }

    private func nearest(in indices: [Int], to organism: Organism, where predicate: (Int) -> Bool) -> Int? {
        var best: Int?
        var bestDistance = Double.greatestFiniteMagnitude
        for index in indices where predicate(index) {
            let distance = ecosystem.organisms[index].position.distanceSquared(to: organism.position)
            if distance < bestDistance {
                bestDistance = distance
                best = index
            }
        }
        return best
    }

    private func nearestFood(_ indices: [Int], to point: Vector2) -> Int? {
        var best: Int?
        var bestDistance = Double.greatestFiniteMagnitude
        for index in indices {
            let distance = ecosystem.food[index].position.distanceSquared(to: point)
            if distance < bestDistance {
                bestDistance = distance
                best = index
            }
        }
        return best
    }

    private func seek(_ target: Vector2, organism: Organism, maxSpeed: Double) -> Vector2 {
        let desired = (target - organism.position).normalized() * maxSpeed
        return desired - organism.velocity
    }

    private func flee(from threat: Vector2, organism: Organism, maxSpeed: Double) -> Vector2 {
        let desired = (organism.position - threat).normalized() * maxSpeed
        return desired - organism.velocity
    }

    private func wander(_ organism: Organism, maxSpeed: Double) -> Vector2 {
        let desired = Vector2(angle: organism.heading + organism.wanderAngle, length: maxSpeed)
        return desired - organism.velocity
    }

    private func separate(_ organism: Organism, neighbors: [Int], desired: Double, sameSpeciesOnly: Bool = false) -> Vector2 {
        var push = Vector2.zero
        var count = 0
        for index in neighbors {
            let other = ecosystem.organisms[index]
            if sameSpeciesOnly, other.species != organism.species { continue }
            let offset = organism.position - other.position
            let distance = offset.length
            if distance < 0.8 {
                push += Vector2(angle: ecosystem.rng.nextDouble(in: 0...(.pi * 2)), length: desired)
                count += 1
                continue
            }
            if distance < desired {
                push += offset.normalized() * (desired - distance)
                count += 1
            }
        }
        guard count > 0 else { return .zero }
        return push / Double(count)
    }

    private func cursorForce(for organism: Organism, maxSpeed: Double) -> Vector2 {
        guard influence.cursorActivity > 0.08, let cursor = influence.cursor else { return .zero }
        let distance = organism.position.distance(to: cursor)
        let radius = 190.0
        guard distance < radius, distance > 0.4 else { return .zero }
        let closeness = (radius - distance) / radius
        let temperament: Double
        switch organism.species {
        case .glider: temperament = 1.35
        case .hunter: temperament = 0.75
        case .bloomer: temperament = 0.4
        }
        return flee(from: cursor, organism: organism, maxSpeed: maxSpeed) * closeness * influence.cursorActivity * 2.1 * temperament
    }

    private func boundaryForce(_ position: Vector2) -> Vector2 {
        let margin = 56.0
        var force = Vector2.zero
        if position.x < margin { force.x += (margin - position.x) * 2.4 }
        if position.x > ecosystem.environment.width - margin {
            force.x -= (position.x - (ecosystem.environment.width - margin)) * 2.4
        }
        if position.y < margin { force.y += (margin - position.y) * 2.4 }
        if position.y > ecosystem.environment.height - margin {
            force.y -= (position.y - (ecosystem.environment.height - margin)) * 2.4
        }
        return force
    }

    private func contain(_ organism: inout Organism, width: Double, height: Double) {
        if organism.position.x < 2 {
            organism.position.x = 2
            organism.velocity.x = abs(organism.velocity.x) * 0.35
        } else if organism.position.x > width - 2 {
            organism.position.x = width - 2
            organism.velocity.x = -abs(organism.velocity.x) * 0.35
        }
        if organism.position.y < 2 {
            organism.position.y = 2
            organism.velocity.y = abs(organism.velocity.y) * 0.35
        } else if organism.position.y > height - 2 {
            organism.position.y = height - 2
            organism.velocity.y = -abs(organism.velocity.y) * 0.35
        }
    }

    private func resolveMeals(_ spatial: SpatialIndex) {
        var consumed: Set<UUID> = []
        for index in ecosystem.organisms.indices {
            guard ecosystem.organisms[index].isAlive else { continue }
            let organism = ecosystem.organisms[index]
            let reach = organism.size * 0.85 + 8
            let nearby = spatial.foodIndices(near: organism.position, radius: reach)
            guard let mealIndex = nearby.first(where: { !consumed.contains(ecosystem.food[$0].id) && ecosystem.food[$0].position.distance(to: organism.position) <= reach }) else { continue }
            let meal = ecosystem.food[mealIndex]
            consumed.insert(meal.id)
            ecosystem.organisms[index].energy = min(configuration.maxEnergy, ecosystem.organisms[index].energy + meal.energy)
            ecosystem.organisms[index].state = .feeding
            ecosystem.organisms[index].stateLock = 0.28
            ecosystem.feedings += 1
            visualEvents.append(VisualEvent(
                kind: .feed,
                position: meal.position,
                hue: organism.species.baseHue + organism.genome.hueShift
            ))
        }
        if !consumed.isEmpty {
            ecosystem.food.removeAll { consumed.contains($0.id) }
        }
    }

    private func resolvePredation() {
        for index in ecosystem.organisms.indices {
            guard ecosystem.organisms[index].species == .hunter, ecosystem.organisms[index].isAlive else { continue }
            guard ecosystem.organisms[index].energy < 48, ecosystem.organisms[index].actionCooldown <= 0 else { continue }
            let hunter = ecosystem.organisms[index]
            var preyIndex: Int?
            var best = Double.greatestFiniteMagnitude
            for candidate in ecosystem.organisms.indices where candidate != index && ecosystem.organisms[candidate].isAlive {
                guard isPrey(candidate, for: hunter) else { continue }
                let prey = ecosystem.organisms[candidate]
                let reach = hunter.size * 0.62 + prey.size * 0.32
                let distance = hunter.position.distance(to: prey.position)
                if distance < reach, distance < best {
                    best = distance
                    preyIndex = candidate
                }
            }
            guard let preyIndex else { continue }
            var prey = ecosystem.organisms[preyIndex]
            beginDeath(&prey, crumb: false)
            ecosystem.organisms[preyIndex] = prey
            ecosystem.organisms[index].energy = min(configuration.maxEnergy, ecosystem.organisms[index].energy + 26)
            ecosystem.organisms[index].actionCooldown = 7.5
            ecosystem.organisms[index].state = .feeding
            ecosystem.organisms[index].stateLock = 0.35
            visualEvents.append(VisualEvent(kind: .feed, position: prey.position, hue: SpeciesKind.hunter.baseHue))
        }
    }

    private func resolveReproduction(_ dt: Double) {
        let livingCount = ecosystem.organisms.reduce(into: 0) { $0 += $1.isAlive ? 1 : 0 }
        guard livingCount < configuration.maxOrganisms else { return }
        var children: [Organism] = []
        for index in ecosystem.organisms.indices {
            guard ecosystem.organisms[index].isAlive else { continue }
            let parent = ecosystem.organisms[index]
            guard parent.reproductionCooldown <= 0 else { continue }
            guard parent.age > 8 else { continue }
            guard parent.energy > parent.reproductionThreshold else { continue }
            guard parent.energy - configuration.reproductionEnergyCost > 20 else { continue }
            var chance = configuration.reproductionChancePerSecond * dt
            let projected = livingCount + children.count
            if projected > 120 { chance *= 0.4 }
            if projected > 160 { chance *= 0.35 }
            guard ecosystem.rng.chance(chance) else { continue }
            guard projected < configuration.maxOrganisms else { break }

            let mutationChance = ecosystem.mutationBoostRemaining > 0 ? max(configuration.mutationChance, 0.82) : configuration.mutationChance
            var genome = parent.genome
            var mutated = false
            if ecosystem.rng.chance(mutationChance) {
                genome = genome.mutated(for: parent.species, rng: &ecosystem.rng)
                mutated = true
                ecosystem.mutations += 1
            }
            let angle = ecosystem.rng.nextDouble(in: 0...(.pi * 2))
            let distance = parent.size + 12
            var childPosition = parent.position + Vector2(angle: angle, length: distance)
            childPosition.x = MathUtilities.clamp(childPosition.x, 6, ecosystem.environment.width - 6)
            childPosition.y = MathUtilities.clamp(childPosition.y, 6, ecosystem.environment.height - 6)
            let child = Organism(
                id: UUID(),
                species: parent.species,
                position: childPosition,
                velocity: Vector2(angle: angle, length: genome.speed * 0.2),
                heading: angle,
                energy: configuration.childEnergy,
                age: 0,
                genome: genome,
                state: .wandering,
                generation: parent.generation + 1,
                lineageID: parent.lineageID,
                reproductionCooldown: 12,
                actionCooldown: 4,
                wanderAngle: 0,
                stateLock: 0.4
            )
            children.append(child)
            ecosystem.organisms[index].energy -= configuration.reproductionEnergyCost
            ecosystem.organisms[index].reproductionCooldown = parent.species == .hunter ? 18 : 13
            ecosystem.organisms[index].state = .reproducing
            ecosystem.organisms[index].stateLock = 0.7
            ecosystem.births += 1
            visualEvents.append(VisualEvent(
                kind: .birth,
                position: childPosition,
                hue: parent.species.baseHue + genome.hueShift
            ))
            if mutated {
                visualEvents.append(VisualEvent(kind: .mutation, position: childPosition, hue: parent.species.baseHue + genome.hueShift))
            }
        }
        ecosystem.organisms.append(contentsOf: children)
    }

    private func resolveDeaths() {
        var removed = false
        ecosystem.organisms.removeAll { organism in
            let finished = organism.state == .dying && organism.stateLock <= 0
            if finished { removed = true }
            return finished
        }
        if removed {
            // Counters were already incremented when death began.
        }
    }

    private func beginDeath(_ organism: inout Organism, crumb: Bool) {
        guard organism.state != .dying else { return }
        organism.state = .dying
        organism.stateLock = 0.55
        organism.energy = 0
        organism.velocity = .zero
        ecosystem.deaths += 1
        visualEvents.append(VisualEvent(
            kind: .death,
            position: organism.position,
            hue: organism.species.baseHue + organism.genome.hueShift
        ))
        if crumb {
            ecosystem.spawnFood(kind: .crumb, around: organism.position, configuration: configuration)
        }
    }

    private func recoverIfNeeded() {
        let living = ecosystem.organisms.filter(\.isAlive).count
        guard living < configuration.minimumPopulation, ecosystem.recoveryCooldown <= 0 else { return }
        let additions = min(max(configuration.minimumPopulation - living + 3, 1), 16)
        let speciesCycle: [SpeciesKind] = [.glider, .bloomer, .glider, .bloomer, .hunter, .glider]
        for offset in 0..<additions {
            ecosystem.addFounder(speciesCycle[offset % speciesCycle.count])
        }
        for _ in 0..<18 {
            ecosystem.spawnFood(kind: .nutrient, around: nil, configuration: configuration)
        }
        ecosystem.recoveryCooldown = 45
        let center = Vector2(x: ecosystem.environment.width * 0.58, y: ecosystem.environment.height * 0.4)
        visualEvents.append(VisualEvent(kind: .recovery, position: center, hue: 0.48))
        ecosystem.record("A quiet bloom restored the shallows.")
        EdenLog.info(EdenLog.simulation, "Population recovery added \(additions) organisms")
    }

    private func clampEveryone() {
        let width = ecosystem.environment.width
        let height = ecosystem.environment.height
        for index in ecosystem.organisms.indices {
            contain(&ecosystem.organisms[index], width: width, height: height)
        }
        for index in ecosystem.food.indices {
            ecosystem.food[index].position.x = MathUtilities.clamp(ecosystem.food[index].position.x, 4, ecosystem.environment.width - 4)
            ecosystem.food[index].position.y = MathUtilities.clamp(ecosystem.food[index].position.y, 4, ecosystem.environment.height - 4)
        }
    }
}

private extension Array {
    func shuffled(using rng: inout SplitMix64) -> [Element] {
        var copy = self
        guard copy.count > 1 else { return copy }
        for index in stride(from: copy.count - 1, through: 1, by: -1) {
            let swap = rng.nextInt(in: 0...index)
            copy.swapAt(index, swap)
        }
        return copy
    }
}
