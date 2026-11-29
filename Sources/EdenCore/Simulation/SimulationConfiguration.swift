import Foundation

public struct SimulationConfiguration: Equatable, Sendable {
    public var fixedStep: Double
    public var maxOrganisms: Int
    public var minimumPopulation: Int
    public var maxFood: Int
    public var targetFood: Int
    public var initialOrganismTarget: Int
    public var initialFood: Int
    public var foodSpawnPerSecond: Double
    public var reproductionChancePerSecond: Double
    public var mutationChance: Double
    public var reproductionEnergyCost: Double
    public var childEnergy: Double
    public var foodEnergy: Double
    public var maxEnergy: Double

    public init(
        fixedStep: Double = 1.0 / 30.0,
        maxOrganisms: Int = 220,
        minimumPopulation: Int = 12,
        maxFood: Int = 280,
        targetFood: Int = 150,
        initialOrganismTarget: Int = 58,
        initialFood: Int = 150,
        foodSpawnPerSecond: Double = 7,
        reproductionChancePerSecond: Double = 0.12,
        mutationChance: Double = 0.14,
        reproductionEnergyCost: Double = 34,
        childEnergy: Double = 30,
        foodEnergy: Double = 22,
        maxEnergy: Double = 100
    ) {
        self.fixedStep = fixedStep
        self.maxOrganisms = maxOrganisms
        self.minimumPopulation = minimumPopulation
        self.maxFood = maxFood
        self.targetFood = targetFood
        self.initialOrganismTarget = initialOrganismTarget
        self.initialFood = initialFood
        self.foodSpawnPerSecond = foodSpawnPerSecond
        self.reproductionChancePerSecond = reproductionChancePerSecond
        self.mutationChance = mutationChance
        self.reproductionEnergyCost = reproductionEnergyCost
        self.childEnergy = childEnergy
        self.foodEnergy = foodEnergy
        self.maxEnergy = maxEnergy
    }

    public static let `default` = SimulationConfiguration()
}
