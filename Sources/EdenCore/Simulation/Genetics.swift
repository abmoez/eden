import Foundation

public struct Genome: Codable, Equatable, Sendable {
    public var speed: Double
    public var size: Double
    public var perception: Double
    public var efficiency: Double
    public var reproductionThreshold: Double
    public var hueShift: Double
    public var glow: Double
    public var wanderBias: Double

    public init(
        speed: Double,
        size: Double,
        perception: Double,
        efficiency: Double,
        reproductionThreshold: Double,
        hueShift: Double,
        glow: Double,
        wanderBias: Double
    ) {
        self.speed = speed
        self.size = size
        self.perception = perception
        self.efficiency = efficiency
        self.reproductionThreshold = reproductionThreshold
        self.hueShift = hueShift
        self.glow = glow
        self.wanderBias = wanderBias
    }

    public func clamped(for species: SpeciesKind) -> Genome {
        let base = species.baseline
        var copy = self
        copy.speed = MathUtilities.clamp(speed, base.speed * 0.72, base.speed * 1.38)
        copy.size = MathUtilities.clamp(size, base.size * 0.75, base.size * 1.35)
        copy.perception = MathUtilities.clamp(perception, base.perception * 0.7, base.perception * 1.4)
        copy.efficiency = MathUtilities.clamp(efficiency, 0.7, 1.5)
        copy.reproductionThreshold = MathUtilities.clamp(reproductionThreshold, 58, 96)
        copy.hueShift = MathUtilities.clamp(hueShift, -0.06, 0.06)
        copy.glow = MathUtilities.clamp(glow, 0.55, 1.45)
        copy.wanderBias = MathUtilities.clamp(wanderBias, 0.3, 1.7)
        return copy
    }

    /// Changes a single trait by a small amount. Most of the genome stays intact.
    public func mutated(for species: SpeciesKind, rng: inout SplitMix64) -> Genome {
        var copy = self
        switch rng.nextInt(in: 0...6) {
        case 0:
            copy.speed *= rng.nextDouble(in: 0.93...1.07)
        case 1:
            copy.size *= rng.nextDouble(in: 0.94...1.06)
        case 2:
            copy.perception *= rng.nextDouble(in: 0.93...1.07)
        case 3:
            copy.efficiency *= rng.nextDouble(in: 0.95...1.05)
        case 4:
            copy.reproductionThreshold += rng.nextDouble(in: -3...3)
        case 5:
            copy.hueShift += rng.nextDouble(in: -0.02...0.02)
        default:
            copy.glow *= rng.nextDouble(in: 0.92...1.08)
        }
        if rng.chance(0.35) {
            copy.wanderBias *= rng.nextDouble(in: 0.94...1.06)
        }
        return copy.clamped(for: species)
    }

    func varied(for species: SpeciesKind, rng: inout SplitMix64) -> Genome {
        var copy = self
        copy.speed *= rng.nextDouble(in: 0.90...1.10)
        copy.size *= rng.nextDouble(in: 0.90...1.10)
        copy.perception *= rng.nextDouble(in: 0.92...1.08)
        copy.efficiency *= rng.nextDouble(in: 0.94...1.06)
        copy.reproductionThreshold += rng.nextDouble(in: -4...4)
        copy.hueShift = rng.nextDouble(in: -0.025...0.025)
        copy.glow *= rng.nextDouble(in: 0.88...1.12)
        copy.wanderBias *= rng.nextDouble(in: 0.85...1.15)
        return copy.clamped(for: species)
    }
}
